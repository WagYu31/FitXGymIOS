import SwiftUI
import MapKit

struct ClubsView: View {
    @ObservedObject var session: FitXSession
    let onOpenQR: () -> Void
    let onOpenProfile: () -> Void

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: -6.2778, longitude: 106.7124),
            span: MKCoordinateSpan(latitudeDelta: 0.16, longitudeDelta: 0.16)
        )
    )
    @State private var showPaymentSheet = false
    @State private var showFreezeConfirm = false

    private let amenities = [
        ("clock.fill", "24/7 Access"),
        ("dumbbell.fill", "90+ Machines"),
        ("flame.fill", "Sauna & Ice Bath"),
        ("figure.pilates", "Pilatex Studio"),
        ("drop.fill", "Free Towel"),
        ("sparkles", "Les Mills")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.isLiveAPI ? "X-SQUAD • GO API LIVE" : "X-SQUAD MEMBER")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(FitXTheme.primaryTextOnLight)
                        Text("Clubs & Pass")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                    }
                    Spacer()
                    ProfileAvatarButton(avatarImage: session.avatarImage, size: 40, showBadge: true, action: onOpenProfile)
                }
                .padding(.top, 12)

                // Dark metallic All-Club Member Card featuring official FITX logo + Payment upgrade
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image("fitx_logo")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 36)
                        Spacer()
                        Text(session.isFrozen ? "FROZEN (CUTI)" : session.membershipTier.uppercased())
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(session.isFrozen ? .white : FitXTheme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(session.isFrozen ? Color.cyan : FitXTheme.electricLime, in: Capsule())
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.memberName)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(session.isFrozen ? "Frozen until \(session.frozenUntil) • Expiry paused" : "\(session.memberID)  •  Active until \(session.membershipExpiresAt)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.72))
                        HStack(spacing: 12) {
                            Label("\(session.pilatexCredits) Pilatex", systemImage: "ticket.fill")
                                .foregroundStyle(FitXTheme.primary)
                            Label("\(session.ptSessionsBalance) PT", systemImage: "figure.strengthtraining.traditional")
                                .foregroundStyle(FitXTheme.primary)
                            Label("Strikes: \(session.lateCancelStrikes)/3", systemImage: "exclamationmark.shield.fill")
                                .foregroundStyle(session.lateCancelStrikes > 0 ? .orange : .white.opacity(0.68))
                        }
                        .font(.caption2.weight(.bold))
                        .padding(.top, 2)
                    }

                    HStack(spacing: 8) {
                        Button {
                            showPaymentSheet = true
                        } label: {
                            Label("Top Up / Renew", systemImage: "creditcard.fill")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 9)
                                .background(.white.opacity(0.14), in: Capsule())
                                .overlay(Capsule().stroke(.white.opacity(0.24), lineWidth: 1))
                        }

                        Button {
                            if session.isFrozen {
                                Task { _ = await session.toggleFreezeMembership() }
                            } else {
                                showFreezeConfirm = true
                            }
                        } label: {
                            Label(session.isFrozen ? "Unfreeze" : "Freeze", systemImage: "snowflake")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(session.isFrozen ? FitXTheme.ink : .cyan)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 9)
                                .background(session.isFrozen ? Color.cyan : Color.cyan.opacity(0.18), in: Capsule())
                        }

                        Spacer()

                        Button(action: onOpenQR) {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundStyle(FitXTheme.ink)
                                .frame(width: 36, height: 36)
                                .background(FitXTheme.primary, in: Circle())
                        }
                    }
                }
                .padding(20)
                .background {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [FitXTheme.brandDark, Color(red: 0.12, green: 0.15, blue: 0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .shadow(color: .black.opacity(0.16), radius: 14, y: 8)

                // Recent Midtrans Payment Receipts (visible after checkout)
                if !session.payments.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recent Payments")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                        ForEach(session.payments.prefix(3)) { pay in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pay.planName)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text("\(pay.orderID) • \(pay.provider) \(pay.paymentMethod)")
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(pay.formattedAmount)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text(pay.status)
                                        .font(.caption2.weight(.heavy))
                                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                                }
                            }
                            .padding(12)
                            .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

                // Interactive Apple MapKit Club Locator (10 FITX branches)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Club Locator Map")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                        Spacer()
                        Button {
                            openInAppleMaps(club: session.selectedClub)
                        } label: {
                            Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(FitXTheme.primaryTextOnLight)
                        }
                    }

                    Map(position: $cameraPosition) {
                        ForEach(session.clubs) { club in
                            Annotation(club.name, coordinate: club.coordinate) {
                                Button {
                                    focusClub(club)
                                } label: {
                                    VStack(spacing: 2) {
                                        Image(systemName: "dumbbell.fill")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(club.id == session.selectedClub.id ? FitXTheme.ink : .white)
                                            .frame(width: 30, height: 30)
                                            .background(
                                                club.id == session.selectedClub.id ? FitXTheme.primary : FitXTheme.brandDark,
                                                in: Circle()
                                            )
                                            .overlay(Circle().stroke(.white, lineWidth: 2))
                                            .shadow(radius: 4)
                                    }
                                }
                            }
                        }
                    }
                    .frame(height: 196)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(FitXTheme.fieldBorder, lineWidth: 1)
                    )
                }

                // Included Facilities Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(amenities, id: \.1) { icon, title in
                        VStack(spacing: 6) {
                            Image(systemName: icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(FitXTheme.primaryTextOnLight)
                            Text(title)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(FitXTheme.ink)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                // FITX Club Locations
                VStack(alignment: .leading, spacing: 12) {
                    Text("FITX 24/7 Clubs (\(session.clubs.count))")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)

                    ForEach(session.clubs) { club in
                        let isSelected = club.id == session.selectedClub.id
                        Button {
                            focusClub(club)
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 8) {
                                        Text(club.name)
                                            .font(.system(size: 15.5, weight: .bold, design: .rounded))
                                            .foregroundStyle(FitXTheme.ink)
                                        Text(club.crowdLevel)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(club.crowdLevel == "Quiet" ? FitXTheme.primaryTextOnLight : Color(red: 0.85, green: 0.45, blue: 0.0))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(
                                                (club.crowdLevel == "Quiet" ? FitXTheme.primary : Color.orange).opacity(0.18),
                                                in: Capsule()
                                            )
                                    }
                                    Text(club.address)
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                        .multilineTextAlignment(.leading)

                                    HStack(spacing: 6) {
                                        ForEach(club.perks.prefix(3), id: \.self) { perk in
                                            Text(perk)
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundStyle(FitXTheme.ink.opacity(0.75))
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 3)
                                                .background(FitXTheme.surface, in: Capsule())
                                        }
                                    }
                                }

                                Spacer()

                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22))
                                    .foregroundStyle(isSelected ? FitXTheme.primaryDeep : FitXTheme.fieldBorder)
                            }
                            .padding(14)
                            .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(isSelected ? FitXTheme.primaryDeep : .clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(FitXTheme.surface)
        .onAppear {
            focusClub(session.selectedClub)
        }
        .sheet(isPresented: $showPaymentSheet) {
            MembershipPaymentSheet(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .confirmationDialog("Freeze / Cuti Membership FITX", isPresented: $showFreezeConfirm, titleVisibility: .visible) {
            Button("Freeze 14 Hari (Jeda Gate QR & Booking)") {
                Task { _ = await session.toggleFreezeMembership(days: 14) }
            }
            Button("Freeze 30 Hari (Cuti Bulanan)") {
                Task { _ = await session.toggleFreezeMembership(days: 30) }
            }
            Button("Batal", role: .cancel) {}
        } message: {
            Text("Selama status FROZEN, masa berlaku membership dijeda dan akses Gate 24/7, Booking Kelas, serta PT dinonaktifkan sementara.")
        }
    }

    private func focusClub(_ club: FitXClub) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            session.selectedClub = club
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: club.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                )
            )
        }
    }

    private func openInAppleMaps(club: FitXClub) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: club.coordinate))
        item.name = club.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}

struct MembershipPaymentSheet: View {
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPlanID: String = "allclub-1m"
    @State private var selectedMethod: String = "QRIS"
    @State private var isProcessing = false
    @State private var receipt: PaymentRecord?

    private let methods = ["QRIS", "BCA Virtual Account", "GoPay"]

    private var selectedPlan: MembershipPlan {
        session.plans.first(where: { $0.id == selectedPlanID }) ?? session.plans[0]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let receipt {
                        receiptBanner(receipt)
                    }

                    Text("Pilih Paket Membership")
                        .font(.headline)
                        .foregroundStyle(FitXTheme.ink)

                    ForEach(session.plans) { plan in
                        let isSelected = plan.id == selectedPlanID
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                selectedPlanID = plan.id
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(plan.name)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(FitXTheme.ink)
                                    Spacer()
                                    if plan.popular {
                                        Text("POPULAR")
                                            .font(.caption2.weight(.heavy))
                                            .foregroundStyle(FitXTheme.ink)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(FitXTheme.primary, in: Capsule())
                                    }
                                }
                                Text(plan.tagline)
                                    .font(.caption)
                                    .foregroundStyle(FitXTheme.muted)

                                HStack(alignment: .firstTextBaseline) {
                                    Text(plan.formattedPrice)
                                        .font(.system(size: 20, weight: .black, design: .rounded))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text("/ \(plan.durationDays) hari")
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(plan.highlights, id: \.self) { h in
                                        Label(h, systemImage: "checkmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(FitXTheme.ink.opacity(0.85))
                                    }
                                }
                                .padding(.top, 2)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(isSelected ? FitXTheme.primaryDeep : FitXTheme.fieldBorder, lineWidth: isSelected ? 2 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Text("Metode Pembayaran (Midtrans Gateway)")
                        .font(.headline)
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.top, 4)

                    HStack(spacing: 10) {
                        ForEach(methods, id: \.self) { method in
                            let active = selectedMethod == method
                            Button {
                                selectedMethod = method
                            } label: {
                                Text(method)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(active ? FitXTheme.ink : FitXTheme.muted)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity)
                                    .background(active ? FitXTheme.primary : .white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(active ? FitXTheme.primaryDeep : FitXTheme.fieldBorder, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        isProcessing = true
                        Task {
                            let res = await session.checkoutAndPay(plan: selectedPlan, method: selectedMethod)
                            withAnimation {
                                receipt = res
                                isProcessing = false
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isProcessing {
                                ProgressView().tint(FitXTheme.ink)
                            } else {
                                Image(systemName: "lock.shield.fill")
                            }
                            Text(isProcessing ? "Verifying Midtrans Webhook..." : "Bayar \(selectedPlan.formattedPrice) via \(selectedMethod)")
                        }
                        .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(isProcessing)
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .background(FitXTheme.surface)
            .navigationTitle("FITX Membership")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func receiptBanner(_ rec: PaymentRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Pembayaran Lunas (SHA-512 Webhook Verified)", systemImage: "checkmark.seal.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(FitXTheme.ink)
            Text("\(rec.planName) • \(rec.formattedAmount) via \(rec.paymentMethod)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(FitXTheme.ink.opacity(0.85))
            Text("Order ID: \(rec.orderID) • Status: \(rec.status)")
                .font(.caption2.monospaced())
                .foregroundStyle(FitXTheme.ink.opacity(0.75))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
