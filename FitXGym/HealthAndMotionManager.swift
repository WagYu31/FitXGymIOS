import Foundation
import HealthKit
import CoreMotion

struct WearableSnapshot {
    var steps: Int?
    var distanceKM: Double?
    var moveKcal: Int?
    var exerciseMin: Int?
    var standHrs: Int?
    var heartRateBPM: Int?
    var sourceLabel: String
    var statusMessage: String
}

/// Unified physical-device fitness sensor manager:
/// 1) Apple HealthKit (Apple Watch + Garmin Connect synced to Apple Health)
/// 2) Automatic CoreMotion CMPedometer fallback (works on physical iPhone even with a Free Apple ID)
@MainActor
final class HealthAndMotionManager {
    static let shared = HealthAndMotionManager()

    private let healthStore = HKHealthStore()
    private let pedometer = CMPedometer()

    func syncToday(simulatorDevice: String = "Apple Watch") async -> WearableSnapshot {
        #if targetEnvironment(simulator)
        try? await Task.sleep(for: .milliseconds(550))
        let timeStr = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        if simulatorDevice == "Garmin" {
            return WearableSnapshot(
                steps: 7842,
                distanceKM: 6.14,
                moveKcal: 412,
                exerciseMin: 44,
                standHrs: 9,
                heartRateBPM: 132,
                sourceLabel: "Garmin • Apple Health",
                statusMessage: "Simulasi Garmin Connect tersinkron (\(timeStr)). Di iPhone fisik membaca HKHealthStore/CoreMotion asli."
            )
        }
        return WearableSnapshot(
            steps: 6420,
            distanceKM: 4.86,
            moveKcal: 348,
            exerciseMin: 36,
            standHrs: 8,
            heartRateBPM: 118,
            sourceLabel: "Apple Watch • Health",
            statusMessage: "Simulasi Apple Watch tersinkron (\(timeStr)). Di iPhone fisik membaca HKHealthStore/CoreMotion asli."
        )
        #else
        // 1. Try Apple HealthKit first (Apple Watch + Garmin Connect via Apple Health)
        if HKHealthStore.isHealthDataAvailable() {
            if let hkSnap = await trySyncHealthKit() {
                return hkSnap
            }
        }

        // 2. Fallback to CoreMotion CMPedometer (works with Free Apple ID on physical iPhone)
        if CMPedometer.isStepCountingAvailable() {
            if let motionSnap = await queryCoreMotionToday() {
                return motionSnap
            }
        }

        return WearableSnapshot(
            steps: nil, distanceKM: nil, moveKcal: nil, exerciseMin: nil, standHrs: nil, heartRateBPM: nil,
            sourceLabel: "Sensor Unavailable",
            statusMessage: "Izin Motion / Health belum diberikan. Cek Settings → Privacy → Motion & Fitness / Health."
        )
        #endif
    }

    func startLivePedometerUpdates(onUpdate: @escaping @MainActor (Int, Double) -> Void) {
        guard CMPedometer.isStepCountingAvailable() else { return }
        let startOfDay = Calendar.current.startOfDay(for: Date())
        pedometer.startUpdates(from: startOfDay) { data, _ in
            guard let data else { return }
            let steps = data.numberOfSteps.intValue
            let km = (data.distance?.doubleValue ?? 0) / 1000.0
            Task { @MainActor in
                onUpdate(steps, km)
            }
        }
    }

    func stopLivePedometerUpdates() {
        pedometer.stopUpdates()
    }

    // MARK: - Apple HealthKit (Apple Watch & Garmin Connect)

    private func trySyncHealthKit() async -> WearableSnapshot? {
        let types: Set<HKObjectType> = Set([
            HKObjectType.quantityType(forIdentifier: .stepCount),
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning),
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned),
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime),
            HKObjectType.quantityType(forIdentifier: .appleStandTime),
            HKObjectType.quantityType(forIdentifier: .heartRate)
        ].compactMap { $0 })

        do {
            try await healthStore.requestAuthorization(toShare: [], read: types)
        } catch {
            // Usually missing paid HealthKit entitlement on Free Apple ID -> fall back cleanly to CoreMotion
            return nil
        }

        let startOfDay = Calendar.current.startOfDay(for: Date())
        let now = Date()

        let steps = await sumQuantity(.stepCount, unit: .count(), from: startOfDay, to: now)
        let meters = await sumQuantity(.distanceWalkingRunning, unit: .meter(), from: startOfDay, to: now)
        let kcal = await sumQuantity(.activeEnergyBurned, unit: .kilocalorie(), from: startOfDay, to: now)
        let exercise = await sumQuantity(.appleExerciseTime, unit: .minute(), from: startOfDay, to: now)
        let standMin = await sumQuantity(.appleStandTime, unit: .minute(), from: startOfDay, to: now)
        let (hrBPM, hrSource) = await latestHeartRateAndSource()
        let stepSource = await latestSourceName(for: .stepCount)

        let detectedSource = classifySource(primary: hrSource ?? stepSource)
        let hasAnyData = (steps ?? 0) > 0 || (kcal ?? 0) > 0 || hrBPM != nil

        // If HealthKit returned 0 (e.g. simulator or permission denied), let CoreMotion try before giving up
        if !hasAnyData && CMPedometer.isStepCountingAvailable() {
            return nil
        }

        return WearableSnapshot(
            steps: steps.map { Int($0) },
            distanceKM: meters.map { (($0 / 1000.0) * 100).rounded() / 100 },
            moveKcal: kcal.map { Int($0) },
            exerciseMin: exercise.map { Int($0) },
            standHrs: standMin.map { Int($0 / 60.0) },
            heartRateBPM: hrBPM,
            sourceLabel: detectedSource,
            statusMessage: hasAnyData
                ? "Tersinkron live dari \(detectedSource)."
                : "HealthKit aktif, belum ada sampel hari ini (cek izin di app Apple Health / Garmin Connect)."
        )
    }

    private func sumQuantity(_ id: HKQuantityTypeIdentifier, unit: HKUnit, from start: Date, to end: Date) async -> Double? {
        guard let qType = HKQuantityType.quantityType(forIdentifier: id) else { return nil }
        let pred = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { cont in
            let query = HKStatisticsQuery(quantityType: qType, quantitySamplePredicate: pred, options: .cumulativeSum) { _, result, _ in
                let val = result?.sumQuantity()?.doubleValue(for: unit)
                cont.resume(returning: val)
            }
            healthStore.execute(query)
        }
    }

    private func latestHeartRateAndSource() async -> (Int?, String?) {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return (nil, nil) }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let unit = HKUnit.count().unitDivided(by: .minute())
        return await withCheckedContinuation { cont in
            let query = HKSampleQuery(sampleType: hrType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                guard let sample = samples?.first as? HKQuantitySample else {
                    cont.resume(returning: (nil, nil))
                    return
                }
                let bpm = Int(sample.quantity.doubleValue(for: unit).rounded())
                let src = "\(sample.sourceRevision.source.name) \(sample.sourceRevision.source.bundleIdentifier)"
                cont.resume(returning: (bpm, src))
            }
            healthStore.execute(query)
        }
    }

    private func latestSourceName(for id: HKQuantityTypeIdentifier) async -> String? {
        guard let qType = HKQuantityType.quantityType(forIdentifier: id) else { return nil }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return await withCheckedContinuation { cont in
            let query = HKSampleQuery(sampleType: qType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                guard let s = samples?.first else {
                    cont.resume(returning: nil)
                    return
                }
                cont.resume(returning: "\(s.sourceRevision.source.name) \(s.sourceRevision.source.bundleIdentifier)")
            }
            healthStore.execute(query)
        }
    }

    private func classifySource(primary: String?) -> String {
        let raw = (primary ?? "").lowercased()
        if raw.contains("garmin") {
            return "Garmin • Apple Health"
        }
        if raw.contains("watch") {
            return "Apple Watch • Health"
        }
        return "Apple Health"
    }

    // MARK: - CoreMotion CMPedometer (Free Apple ID Compatible)

    private func queryCoreMotionToday() async -> WearableSnapshot? {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let now = Date()
        return await withCheckedContinuation { cont in
            pedometer.queryPedometerData(from: startOfDay, to: now) { data, error in
                guard let data, error == nil else {
                    cont.resume(returning: nil)
                    return
                }
                let steps = data.numberOfSteps.intValue
                let km = (((data.distance?.doubleValue ?? 0) / 1000.0) * 100).rounded() / 100
                cont.resume(returning: WearableSnapshot(
                    steps: steps,
                    distanceKM: km,
                    moveKcal: nil,
                    exerciseMin: nil,
                    standHrs: nil,
                    heartRateBPM: nil,
                    sourceLabel: "iPhone CoreMotion",
                    statusMessage: "Langkah & jarak live dari sensor gerak iPhone (aktif tanpa Apple Developer berbayar)."
                ))
            }
        }
    }
}
