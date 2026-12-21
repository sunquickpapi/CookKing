import SwiftUI

struct MyListView: View {
    @Environment(UserData.self) private var userData
    @State private var text = ""
    @FocusState private var isEditing: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("My List").font(.largeTitle.bold())
                Image("listImage")
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)
                Text("Write Your Notes").font(.headline)
                TextEditor(text: $text)
                    .focused($isEditing)
                    .scrollContentBackground(.hidden)
                    .frame(height: 150)
                    .padding(8)
                    .cardStyle(cornerRadius: 10)
                    .accessibilityLabel("Note")
                Button("Save Note") {
                    userData.addNote(text)
                    text = ""
                    isEditing = false
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                ForEach(userData.notes) { note in
                    SavedItemRow(title: note.text, date: note.date) { userData.deleteNote(note) }
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .cookKingPage()
    }
}

/// A saved note or meal plan with a delete button.
struct SavedItemRow: View {
    let title: String
    let date: Date
    /// Page to open when the row is tapped, if any.
    var route: Route?
    let onDelete: () -> Void

    var body: some View {
        HStack {
            if let route {
                NavigationLink(value: route) { details }.buttonStyle(.plain)
            } else {
                details
            }
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                .labelStyle(.iconOnly)
        }
        .padding()
        .cardStyle(cornerRadius: 10)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).multilineTextAlignment(.leading)
            Text(date.formatted(date: .abbreviated, time: .shortened))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
