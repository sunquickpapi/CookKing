import PhotosUI
import SwiftUI

/// The user's photo, details and cooking preferences.
struct EditProfileView: View {
    @Environment(UserData.self) private var userData
    @Environment(RecipeLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var draft = Profile()
    @State private var photo: Data?
    @State private var isLoaded = false

    @State private var showsPhotoOptions = false
    @State private var showsLibrary = false
    @State private var showsCamera = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var showsDiscard = false
    @State private var showsSaved = false

    private var nameIsValid: Bool { !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var emailIsValid: Bool { ProfileCheck.isValidEmail(draft.email) }
    private var phoneIsValid: Bool { ProfileCheck.isValidPhone(draft.phone) }
    private var hasChanges: Bool { isLoaded && (draft != userData.profile || photo != userData.avatarData) }
    private var canSave: Bool { hasChanges && nameIsValid && emailIsValid && phoneIsValid }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                hero
                aboutCard
                contactCard
                cookingCard
                dietCard
            }
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.groupedPage.ignoresSafeArea())
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(hasChanges)
        .toolbar {
            if hasChanges {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showsDiscard = true }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .bold()
                    .disabled(!canSave)
            }
        }
        .confirmationDialog("Discard your changes?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive) { dismiss() }
            Button("Keep Editing", role: .cancel) {}
        }
        .confirmationDialog("Profile Photo", isPresented: $showsPhotoOptions) {
            Button("Choose Photo") { showsLibrary = true }
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Take Photo") { showsCamera = true }
            }
            if photo != nil {
                Button("Remove Photo", role: .destructive) { withAnimation(.snappy) { photo = nil } }
            }
        }
        .photosPicker(isPresented: $showsLibrary, selection: $pickedItem, matching: .images)
        .onChange(of: pickedItem) {
            guard let item = pickedItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let small = AvatarImage.shrink(data) {
                    withAnimation(.snappy) { photo = small }
                }
                pickedItem = nil
            }
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraPicker { image in
                if let small = AvatarImage.shrink(image) {
                    withAnimation(.snappy) { photo = small }
                }
            }
            .ignoresSafeArea()
        }
        .overlay {
            if showsSaved { savedBadge.transition(.scale.combined(with: .opacity)) }
        }
        .sensoryFeedback(.success, trigger: showsSaved)
        .onAppear {
            // Only once, so coming back from the camera keeps the edits.
            guard !isLoaded else { return }
            draft = userData.profile
            photo = userData.avatarData
            isLoaded = true
        }
    }

    // MARK: Photo

    private var hero: some View {
        VStack(spacing: 14) {
            Button { showsPhotoOptions = true } label: {
                ProfilePicture(name: draft.name.isEmpty ? "?" : draft.name, size: 120,
                               preview: (photo, draft.avatarColor))
                    .overlay { Circle().strokeBorder(Color.white, lineWidth: 4) }
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Color.orange.gradient, in: Circle())
                            .overlay { Circle().strokeBorder(Color.white, lineWidth: 3) }
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Change profile photo")

            VStack(spacing: 4) {
                Text(nameIsValid ? draft.name : "Your Name")
                    .font(.title2.bold())
                    .foregroundStyle(nameIsValid ? Color.primary : Color.secondary)
                    .lineLimit(1)
                Label(draft.skill.title, systemImage: draft.skill.icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.12), in: Capsule())
            }

            if photo == nil {
                HStack(spacing: 14) {
                    ForEach(ProfilePicture.colors.indices, id: \.self) { index in
                        let isChosen = draft.avatarColor == index
                        Button {
                            withAnimation(.snappy) { draft.avatarColor = index }
                        } label: {
                            Circle()
                                .fill(ProfilePicture.colors[index].gradient)
                                .frame(width: 30, height: 30)
                                .overlay {
                                    if isChosen {
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .padding(3)
                                .overlay {
                                    Circle().strokeBorder(isChosen ? ProfilePicture.colors[index] : .clear,
                                                          lineWidth: 2)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Colour \(index + 1)")
                        .accessibilityAddTraits(isChosen ? .isSelected : [])
                    }
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .padding(.bottom, 24)
        .background {
            LinearGradient(colors: [Color.orange.opacity(0.22), Color.orange.opacity(0)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .top)
        }
    }

    // MARK: Details

    private var aboutCard: some View {
        FormCard(title: "About You") {
            FieldRow(icon: "person.fill", label: "Name",
                     error: nameIsValid ? nil : "Your name is needed") {
                TextField("Your name", text: $draft.name)
                    .textContentType(.name)
                    .submitLabel(.next)
            }
            Divider().padding(.leading, 56)
            FieldRow(icon: "text.quote", label: "Bio", note: "\(draft.bio.count)/80") {
                TextField("Home cook from Kedah", text: $draft.bio, axis: .vertical)
                    .lineLimit(1...3)
                    .onChange(of: draft.bio) {
                        if draft.bio.count > 80 { draft.bio = String(draft.bio.prefix(80)) }
                    }
            }
        }
    }

    private var contactCard: some View {
        FormCard(title: "Contact", footer: "Only kept on this phone.") {
            FieldRow(icon: "envelope.fill", label: "Email",
                     error: emailIsValid ? nil : "This doesn't look like an email address") {
                TextField("name@example.com", text: $draft.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Divider().padding(.leading, 56)
            FieldRow(icon: "phone.fill", label: "Phone",
                     error: phoneIsValid ? nil : "Use a number like 012-345 6789") {
                TextField("012-345 6789", text: $draft.phone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }
        }
    }

    // MARK: Cooking

    private var cookingCard: some View {
        FormCard(title: "Cooking") {
            VStack(alignment: .leading, spacing: 10) {
                RowTitle(icon: "chart.bar.fill", title: "Skill")
                Picker("Skill", selection: $draft.skill) {
                    ForEach(CookingSkill.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            .padding(16)

            Divider().padding(.leading, 56)

            VStack(alignment: .leading, spacing: 10) {
                RowTitle(icon: "flame.fill", title: "Spice Level")
                HStack(spacing: 10) {
                    ForEach(SpiceLevel.allCases) { level in
                        spiceButton(level)
                    }
                }
            }
            .padding(16)

            Divider().padding(.leading, 56)

            HStack {
                RowTitle(icon: "person.2.fill", title: "Usually Cooking For")
                Spacer(minLength: 8)
                servingsStepper
            }
            .padding(16)
        }
    }

    private func spiceButton(_ level: SpiceLevel) -> some View {
        let isChosen = draft.spice == level
        return Button {
            withAnimation(.snappy) { draft.spice = level }
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 1) {
                    ForEach(0..<level.chillies, id: \.self) { _ in
                        Image(systemName: "flame.fill").font(.caption)
                    }
                }
                Text(level.title).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isChosen ? Color.white : Color.red)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isChosen ? AnyShapeStyle(Color.red.gradient) : AnyShapeStyle(Color.red.opacity(0.1)),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var servingsStepper: some View {
        HStack(spacing: 10) {
            roundButton("minus", enabled: draft.servings != nil) {
                draft.servings = (draft.servings ?? 1) > 1 ? (draft.servings ?? 1) - 1 : nil
            }
            Text(draft.servings.map { $0 == 1 ? "1 person" : "\($0) people" } ?? "Recipe's own")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .frame(minWidth: 88)
                .contentTransition(.numericText())
            roundButton("plus", enabled: (draft.servings ?? 0) < 5) {
                draft.servings = min((draft.servings ?? 0) + 1, 5)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Usually cooking for")
        .accessibilityValue(draft.servings.map { "\($0) people" } ?? "the recipe's own number")
    }

    private func roundButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: icon)
                .font(.subheadline.bold())
                .foregroundStyle(enabled ? Color.orange : Color.secondary)
                .frame(width: 32, height: 32)
                .background(Color.orange.opacity(enabled ? 0.12 : 0.05), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: Diet

    private var dietCard: some View {
        let hidden = library.recipes.filter { !draft.fits($0) }.count
        let footer = (draft.diets.isEmpty
            ? "Home and Search will hide dishes that don't fit."
            : "Hides \(hidden) of \(library.recipes.count) Cook King recipes on Home and Search.")
            + " Every Cook King recipe is already free of pork and alcohol."

        return FormCard(title: "Diet", footer: footer) {
            ForEach(Array(Diet.allCases.enumerated()), id: \.element) { index, diet in
                if index > 0 { Divider().padding(.leading, 56) }
                Toggle(isOn: Binding(
                    get: { draft.diets.contains(diet) },
                    set: { isOn in
                        withAnimation(.snappy) {
                            if isOn { draft.diets.insert(diet) } else { draft.diets.remove(diet) }
                        }
                    })) {
                    HStack(spacing: 12) {
                        Image(systemName: diet.icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Color.green.gradient, in: RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(diet.title)
                            Text(diet.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .tint(.orange)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: Saving

    private var savedBadge: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(.green)
            Text("Saved").font(.headline)
        }
        .padding(28)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
    }

    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.email = draft.email.trimmingCharacters(in: .whitespaces)
        draft.phone = draft.phone.trimmingCharacters(in: .whitespaces)
        draft.bio = draft.bio.trimmingCharacters(in: .whitespacesAndNewlines)
        userData.profile = draft
        if photo != userData.avatarData { userData.setAvatar(photo) }
        withAnimation(.snappy) { showsSaved = true }
        Task {
            try? await Task.sleep(for: .seconds(0.7))
            dismiss()
        }
    }
}

// MARK: - Pieces

/// A titled white card holding rows, with an optional note below.
private struct FormCard<Content: View>: View {
    let title: String
    var footer: String? = nil
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            VStack(spacing: 0) { content }
                .cardStyle()
                .padding(.horizontal)
            if let footer {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
            }
        }
    }
}

/// One text field with an icon, a small label and a hint when it's wrong.
private struct FieldRow<Input: View>: View {
    let icon: String
    let label: String
    var note: String? = nil
    var error: String? = nil
    @ViewBuilder let input: Input

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(error == nil ? Color.orange : Color.red)
                .frame(width: 28, height: 28)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let note {
                        Text(note)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                input
                if let error {
                    Label(error, systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .transition(.opacity)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .animation(.snappy, value: error)
    }
}

private struct RowTitle: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 28)
            Text(title).font(.body.weight(.medium))
        }
    }
}

// MARK: - Photo helpers

enum AvatarImage {
    /// A square JPEG small enough to keep, cropped from the middle.
    static func shrink(_ data: Data) -> Data? {
        UIImage(data: data).flatMap { shrink($0) }
    }

    static func shrink(_ image: UIImage, side: CGFloat = 480) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = side / min(image.size.width, image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.jpegData(withCompressionQuality: 0.85) { _ in
            image.draw(in: CGRect(x: (side - size.width) / 2, y: (side - size.height) / 2,
                                  width: size.width, height: size.height))
        }
    }
}

/// The camera, for taking a profile photo.
private struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        if UIImagePickerController.isCameraDeviceAvailable(.front) { picker.cameraDevice = .front }
        picker.allowsEditing = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker

        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = (info[.editedImage] ?? info[.originalImage]) as? UIImage {
                parent.onPick(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
