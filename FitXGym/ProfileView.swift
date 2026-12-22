import SwiftUI
import PhotosUI
import UIKit

/// Renders either the member's chosen profile photo or the default FITX portrait.
struct MemberAvatarImage: View {
    let image: UIImage?
    let size: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image("hero_login")
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: size, height: size, alignment: .top)
        .clipShape(Circle())
    }
}

/// Reusable FITX member avatar button used in Home, Summary, and Clubs headers.
struct ProfileAvatarButton: View {
    var avatarImage: UIImage? = nil
    var size: CGFloat = 40
    var showBadge: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                MemberAvatarImage(image: avatarImage, size: size)
                    .overlay(Circle().stroke(FitXTheme.primary, lineWidth: size >= 44 ? 2 : 1.75))
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 2)

                if showBadge {
                    Image(systemName: "person.fill")
                        .font(.system(size: max(8, size * 0.2), weight: .black))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(width: max(16, size * 0.39), height: max(16, size * 0.39))
                        .background(FitXTheme.primary, in: Circle())
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Member Profile & Account")
    }
}

struct ProfileView: View {
    @ObservedObject var session: FitXSession
    let onOpenQR: () -> Void
    let onSignOut: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var showEditProfile = false
    @State private var showWearablesAndGoals = false
    @State private var showPaymentSheet = false
    @State private var showFreezeConfirm = false
    @State private var showDeleteConfirm = false
    @State private var deleteResultMessage: String?
    @State private var copiedReferral = false
    @State private var statusBanner: String?
    @State private var quickPickedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if let statusBanner {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                            Text(statusBanner)
                                .font(.caption.weight(.bold))
                            Spacer()
                        }
                        .foregroundStyle(FitXTheme.ink)
                        .padding(12)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    memberHeaderCard
                    identityAndSafetyCard
                    referralCard
                    preferencesAndBillingCard
                    accountActionsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(FitXTheme.surface)
            .navigationTitle("Profile & Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .onChange(of: quickPickedPhoto) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let rawData = try? await newItem.loadTransferable(type: Data.self),
                       let prepared = FitXSession.prepareAvatarJPEG(from: rawData) {
                        await session.saveAvatar(jpegData: prepared.jpegData)
                        withAnimation {
                            statusBanner = "Foto profil berhasil diperbarui."
                        }
                    }
                    quickPickedPhoto = nil
                }
            }
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileSheet(session: session) {
                withAnimation {
                    statusBanner = "Profil member berhasil diperbarui."
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showWearablesAndGoals) {
            SummaryGoalsAndHealthSheet(session: session)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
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
        .alert("Hapus Akun FITX?", isPresented: $showDeleteConfirm) {
            Button("Batal", role: .cancel) {}
            Button("Ajukan Hapus Akun", role: .destructive) {
                Task {
                    let result = await session.requestAccountDeletion()
                    switch result {
                    case .success(let msg):
                        deleteResultMessage = msg
                    case .failure(let err):
                        deleteResultMessage = err.localizedDescription
                    }
                }
            }
        } message: {
            Text("Sesuai kebijakan privasi & App Store, data akun dan riwayat latihan akan dijadwalkan dihapus permanen dalam 30 hari. Anda akan keluar dari sesi saat ini.")
        }
        .alert(
            "Status Permintaan Akun",
            isPresented: Binding(
                get: { deleteResultMessage != nil },
                set: { if !$0 { deleteResultMessage = nil } }
            )
        ) {
            Button("OK") {
                deleteResultMessage = nil
                onSignOut()
            }
        } message: {
            Text(deleteResultMessage ?? "")
        }
    }

    private var memberHeaderCard: some View {
        let currentAvatar = session.avatarImage
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                PhotosPicker(selection: $quickPickedPhoto, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        MemberAvatarImage(image: currentAvatar, size: 64)
                            .overlay(Circle().stroke(FitXTheme.primary, lineWidth: 2.5))

                        Image(systemName: "camera.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(FitXTheme.ink)
                            .frame(width: 22, height: 22)
                            .background(FitXTheme.primary, in: Circle())
                            .overlay(Circle().stroke(FitXTheme.brandDark, lineWidth: 1.5))
                    }
                }
                .accessibilityLabel("Ganti Foto Profil")

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(session.memberName)
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Text(session.memberEmail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(session.isFrozen ? "FROZEN" : session.membershipTier.uppercased())
                            .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(session.isFrozen ? .white : FitXTheme.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(session.isFrozen ? Color.cyan : FitXTheme.primary, in: Capsule())

                        Text(session.memberID)
                            .font(.system(size: 10, weight: .semibold).monospaced())
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                statPill(title: "Pilatex", value: "\(session.pilatexCredits) cr")
                statPill(title: "PT 1-on-1", value: "\(session.ptSessionsBalance) sesi")
                statPill(title: "Strikes", value: "\(session.lateCancelStrikes)/3", highlightWarning: session.lateCancelStrikes > 0)
                statPill(title: session.isFrozen ? "Frozen s/d" : "Aktif s/d", value: session.isFrozen ? session.frozenUntil : session.membershipExpiresAt)
            }

            HStack(spacing: 8) {
                Button {
                    showPaymentSheet = true
                } label: {
                    Label("Top Up / Renew", systemImage: "creditcard.fill")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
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
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(session.isFrozen ? FitXTheme.ink : .cyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(session.isFrozen ? Color.cyan : Color.cyan.opacity(0.18), in: Capsule())
                }

                Spacer()

                Button(action: onOpenQR) {
                    HStack(spacing: 5) {
                        Image(systemName: "qrcode.viewfinder")
                        Text("QR")
                    }
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(FitXTheme.primary, in: Capsule())
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [FitXTheme.brandDark, Color(red: 0.12, green: 0.15, blue: 0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
    }

    private func statPill(title: String, value: String, highlightWarning: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
            Text(value)
                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                .foregroundStyle(highlightWarning ? .orange : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var identityAndSafetyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Identitas & Keamanan 24/7")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text("Dipakai untuk OTP, gate anti-sharing, & darurat jam tanpa staff")
                        .font(.caption2)
                        .foregroundStyle(FitXTheme.muted)
                }
                Spacer()
                Button {
                    showEditProfile = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(FitXTheme.primary, in: Capsule())
                }
            }

            VStack(spacing: 10) {
                profileInfoRow(icon: "phone.fill", title: "WhatsApp / OTP", value: session.memberPhone)
                Divider()
                profileInfoRow(icon: "building.2.fill", title: "Home Club", value: session.homeClubName)
                Divider()
                profileInfoRow(
                    icon: "cross.case.fill",
                    title: "Kontak Darurat 24/7",
                    value: session.emergencyContactName.isEmpty
                        ? "Belum diisi — wajib untuk akses 24/7"
                        : "\(session.emergencyContactName) • \(session.emergencyContactPhone)",
                    isAlert: session.emergencyContactName.isEmpty || session.emergencyContactPhone.isEmpty
                )
                Divider()
                profileInfoRow(
                    icon: session.healthWaiverSigned ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                    title: "Health Waiver (PAR-Q)",
                    value: session.healthWaiverSigned ? "Disetujui & Aktif" : "Belum disetujui",
                    isAlert: !session.healthWaiverSigned
                )
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }

    private func profileInfoRow(icon: String, title: String, value: String, isAlert: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isAlert ? .orange : FitXTheme.primaryTextOnLight)
                .frame(width: 30, height: 30)
                .background((isAlert ? Color.orange : FitXTheme.primary).opacity(0.18), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(FitXTheme.muted)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isAlert ? .orange : FitXTheme.ink)
            }
            Spacer()
        }
    }

    private var referralCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ajak Teman (X-Squad Referral)")
                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text("Teman dapat Free Trial All-Club, kamu dapat +1 kredit Pilatex.")
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)
                }
                Spacer()
                Image(systemName: "gift.fill")
                    .font(.title3)
                    .foregroundStyle(FitXTheme.primaryTextOnLight)
            }

            HStack(spacing: 10) {
                Text(session.referralCode)
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundStyle(FitXTheme.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    UIPasteboard.general.string = session.referralCode
                    withAnimation { copiedReferral = true }
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        withAnimation { copiedReferral = false }
                    }
                } label: {
                    Label(copiedReferral ? "Tersalin" : "Copy", systemImage: copiedReferral ? "checkmark" : "doc.on.doc")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                ShareLink(item: "Yuk latihan 24/7 di FITX GYM! Pakai kode referral \(session.referralCode) untuk Free Trial All-Club.") {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }

    private var preferencesAndBillingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pengaturan & Transaksi")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(FitXTheme.ink)

            Button {
                showWearablesAndGoals = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "applewatch.radiowaves.left.and.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(width: 34, height: 34)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wearables, Goals & API")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(FitXTheme.ink)
                        Text("\(session.wearableSourceLabel) • Target \(session.summary.weeklyVisitGoal)x/minggu")
                            .font(.caption)
                            .foregroundStyle(FitXTheme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.muted)
                }
                .padding(12)
                .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Riwayat Pembayaran Midtrans", systemImage: "receipt")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.muted)
                    Spacer()
                    Text("\(session.payments.count) transaksi")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                }

                if session.payments.isEmpty {
                    Text("Belum ada transaksi terbaru. Gunakan Top Up / Renew untuk perpanjang paket atau beli kredit Pilatex/PT.")
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)
                } else {
                    ForEach(session.payments.prefix(3)) { pay in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pay.planName)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(FitXTheme.ink)
                                Text("\(pay.orderID) • \(pay.paymentMethod)")
                                    .font(.caption2)
                                    .foregroundStyle(FitXTheme.muted)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(pay.formattedAmount)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(FitXTheme.ink)
                                Text(pay.status)
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }
                        }
                        .padding(10)
                        .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            .padding(.top, 4)

            Divider()

            HStack(spacing: 10) {
                Image(systemName: "headphones")
                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                VStack(alignment: .leading, spacing: 2) {
                    Text("FITX Care & Darurat 24/7")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.ink)
                    Text("WhatsApp CS: +62 811-247-3489 • Bantuan Gate 24 Jam")
                        .font(.caption2)
                        .foregroundStyle(FitXTheme.muted)
                }
                Spacer()
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }

    private var accountActionsCard: some View {
        VStack(spacing: 10) {
            Button(action: onSignOut) {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(FitXTheme.fieldBorder, lineWidth: 1))
            }

            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label("Ajukan Hapus Akun", systemImage: "trash")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.red.opacity(0.85))
                    .padding(.vertical, 8)
            }
        }
    }
}

private struct EditProfileSheet: View {
    @ObservedObject var session: FitXSession
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var phone = ""
    @State private var homeClubID = "bintaro"
    @State private var emergencyName = ""
    @State private var emergencyPhone = ""
    @State private var healthWaiverSigned = true
    @State private var pickedPhotoItem: PhotosPickerItem?
    @State private var draftAvatarImage: UIImage?
    @State private var draftAvatarJPEG: Data?? = nil
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.red)
                    }
                }

                Section("Foto Profil") {
                    HStack(spacing: 16) {
                        MemberAvatarImage(image: draftAvatarImage, size: 68)
                            .overlay(Circle().stroke(FitXTheme.primary, lineWidth: 2))

                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(selection: $pickedPhotoItem, matching: .images) {
                                Label("Pilih Foto dari Galeri", systemImage: "photo.on.rectangle.angled")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }

                            if draftAvatarImage != nil {
                                Button(role: .destructive) {
                                    draftAvatarImage = nil
                                    draftAvatarJPEG = .some(nil)
                                } label: {
                                    Text("Kembalikan Foto Default")
                                        .font(.caption.weight(.semibold))
                                }
                            } else {
                                Text("Dipakai untuk identitas member & gate 24/7.")
                                    .font(.caption2)
                                    .foregroundStyle(FitXTheme.muted)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Data Member") {
                    TextField("Nama Lengkap", text: $name)
                        .textContentType(.name)
                    HStack {
                        Text("Email")
                            .foregroundStyle(FitXTheme.muted)
                        Spacer()
                        Text(session.memberEmail)
                            .foregroundStyle(FitXTheme.muted)
                    }
                    TextField("No. WhatsApp (+62...)", text: $phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)

                    Picker("Home Club", selection: $homeClubID) {
                        ForEach(session.clubs) { club in
                            Text(club.name).tag(club.id)
                        }
                    }
                }

                Section("Keamanan Gym 24/7 (Jam Tanpa Staff)") {
                    TextField("Nama Kontak Darurat (mis. Ibu/Pasangan)", text: $emergencyName)
                    TextField("No. HP Kontak Darurat", text: $emergencyPhone)
                        .keyboardType(.phonePad)
                    Toggle("Health Waiver (PAR-Q) Disetujui", isOn: $healthWaiverSigned)
                        .tint(FitXTheme.primaryDeep)
                }
            }
            .navigationTitle("Edit Profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        guard !isSaving else { return }
                        isSaving = true
                        errorMessage = nil
                        Task {
                            let err = await session.updateProfile(
                                name: name,
                                phone: phone,
                                homeClubID: homeClubID,
                                emergencyContactName: emergencyName,
                                emergencyContactPhone: emergencyPhone,
                                healthWaiverSigned: healthWaiverSigned,
                                avatarJPEGUpdate: draftAvatarJPEG
                            )
                            isSaving = false
                            if let err {
                                errorMessage = err
                            } else {
                                onSaved()
                                dismiss()
                            }
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save").fontWeight(.bold)
                        }
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                name = session.memberName
                phone = session.memberPhone
                homeClubID = session.homeClubID
                emergencyName = session.emergencyContactName
                emergencyPhone = session.emergencyContactPhone
                healthWaiverSigned = session.healthWaiverSigned
                draftAvatarImage = session.avatarImage
                draftAvatarJPEG = nil
            }
            .onChange(of: pickedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let rawData = try? await newItem.loadTransferable(type: Data.self),
                       let prepared = FitXSession.prepareAvatarJPEG(from: rawData) {
                        draftAvatarImage = prepared.image
                        draftAvatarJPEG = .some(prepared.jpegData)
                    } else {
                        errorMessage = "Gagal membaca foto yang dipilih."
                    }
                    pickedPhotoItem = nil
                }
            }
        }
    }
}
