import SwiftUI
import CloudKit

struct ContentView: View {
    @ObservedObject var model: BoardModel
    @State private var showingShare = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Beba + Mo").font(.system(size: 34, weight: .semibold, design: .serif))
                        Text(Config.text("A little closer, always.", "دايمًا أقرب لبعض.")).foregroundStyle(Color.rose)
                    }
                    Spacer()
                    Button { model.setLanguage(model.language == "en" ? "ar" : "en") } label: {
                        Text(model.language == "en" ? "عربي" : "EN").font(.subheadline.bold()).padding(12).background(.white.opacity(0.8), in: Capsule())
                    }.accessibilityLabel("Change language / تغيير اللغة")
                }
                if model.connected { board } else { onboarding }
                if model.busy { ProgressView().frame(maxWidth: .infinity) }
                if let notice = model.notice {
                    Text(notice).font(.footnote).foregroundStyle(model.isError ? Color.red : Color.cocoa)
                        .padding().frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityLabel(notice)
                }
                Text(Config.text("Just us. One mood. A few words. ♡", "إحنا وبس. إحساس وكلمتين. ♡"))
                    .font(.footnote).foregroundStyle(Color.rose).frame(maxWidth: .infinity).padding(.top, 8)
            }.padding(24)
        }
        .background(Color.cream.ignoresSafeArea()).foregroundStyle(Color.cocoa).tint(.rose)
        .environment(\.layoutDirection, model.language == "ar" ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: model.language))
        .preferredColorScheme(.light)
        .refreshable { await model.refresh() }
        .sheet(isPresented: $showingShare) {
            if let share = model.share { SharingView(share: share, container: model.cloud.container) { error in model.error(error) } }
        }
    }
    var onboarding: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("♡").font(.system(size: 70)).foregroundStyle(Color.rose).frame(maxWidth: .infinity)
            Text(Config.text("Our little corner", "ركننا الصغير")).font(.title2.bold())
            Text(Config.text("One of you creates the board and invites the other. Use separate iCloud accounts.", "واحد فيكم يعمل اللوحة ويبعت دعوة للتاني. كل واحد يستخدم حساب iCloud الخاص بيه."))
                .font(.subheadline)
            Picker(Config.text("I am", "أنا"), selection: $model.person) {
                ForEach(Person.allCases) { Text($0.name).tag($0) }
            }.pickerStyle(.segmented)
            Button { Task { await model.create() } } label: {
                label(Config.text("Create our board", "اعمل لوحتنا"), icon: "heart.fill")
            }.buttonStyle(.borderedProminent).disabled(model.busy)
            Divider()
            Text(Config.text("Received an invitation? Open its link, or paste it here.", "وصلتك دعوة؟ افتح رابطها أو الصقه هنا.")).font(.subheadline)
            TextField(Config.text("iCloud invitation link", "رابط دعوة iCloud"), text: $model.inviteURL)
                .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL).textFieldStyle(.roundedBorder)
            Button { Task { await model.joinURL() } } label: {
                label(Config.text("Join my partner", "انضم لشريكي"), icon: "link")
            }.buttonStyle(.bordered).disabled(model.busy || model.inviteURL.isEmpty)
        }.padding(22).background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 26))
    }
    var board: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text(model.person.partner.name).font(.headline); Spacer(); Image(systemName: "heart.fill").foregroundStyle(Color.rose) }
                if let status = model.partnerStatus {
                    HStack { Text(status.mood.emoji).font(.system(size: 42)); Text(status.mood.title).font(.title2.bold()) }
                    if !status.message.isEmpty { Text(status.message).font(.system(size: 21, design: .serif)).fixedSize(horizontal: false, vertical: true) }
                    HStack(spacing: 4) { Text(Config.text("Updated", "آخر تحديث")); Text(status.date, style: .relative) }.font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(Config.text("Waiting for a little hello…", "مستنيين أول رسالة…")).font(.title3)
                    Text(Config.text("Your partner’s mood will appear here.", "إحساس شريكك هيظهر هنا.")).font(.subheadline)
                }
            }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 26))
            Text(Config.text("How are you, \(model.person.name)?", "حاسس بإيه يا \(model.person.name)؟")).font(.title2.bold())
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Mood.allCases) { mood in
                    Button { model.mood = mood } label: {
                        VStack(spacing: 8) { Text(mood.emoji).font(.system(size: 30)); Text(mood.title).font(.caption.bold()) }
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(model.mood == mood ? Color.rose.opacity(0.17) : Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(model.mood == mood ? Color.rose : Color.clear, lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityAddTraits(model.mood == mood ? .isSelected : [])
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(Config.text("A little message", "رسالة صغيرة")).font(.headline)
                TextField(Config.text("What’s on your mind?", "إيه اللي في بالك؟"), text: $model.message, axis: .vertical)
                    .lineLimit(3...5).padding(16).background(.white, in: RoundedRectangle(cornerRadius: 18))
                    .onChange(of: model.message) { _, value in if value.count > 160 { model.message = String(value.prefix(160)) } }
                Text("\(model.message.count)/160").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing)
            }
            Button { Task { await model.send() } } label: { label(Config.text("Send to \(model.person.partner.name)", "ابعت لـ \(model.person.partner.name)"), icon: "paperplane.fill") }
                .buttonStyle(.borderedProminent).disabled(model.busy)
            if model.location?.shared == false {
                Button { Task { await model.invite(); showingShare = model.share != nil } } label: {
                    label(Config.text("Invite / manage partner", "دعوة / إدارة الشريك"), icon: "person.badge.plus")
                }.buttonStyle(.bordered).disabled(model.busy)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(Config.text("Add your widget", "ضيف الويدجت")).font(.headline)
                Text(Config.text("Hold your Home Screen → Edit → Add Widget → Beba + Mo. Choose the medium widget. Updates follow iOS scheduling; pull down here to refresh.", "اضغط مطولاً على الشاشة الرئيسية ← تعديل ← إضافة أداة ← Beba + Mo. اختار الحجم المتوسط. التحديث حسب توقيت iOS؛ اسحب هنا لتحت للتحديث."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
    func label(_ text: String, icon: String) -> some View { Label(text, systemImage: icon).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8) }
}

struct SharingView: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    var onError: (Error) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onError: onError) }
    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.delegate = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}
    class Coordinator: NSObject, UICloudSharingControllerDelegate {
        let onError: (Error) -> Void
        init(onError: @escaping (Error) -> Void) { self.onError = onError }
        func itemTitle(for csc: UICloudSharingController) -> String? { "Beba + Mo" }
        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) { onError(error) }
    }
}
