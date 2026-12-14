import SwiftUI

extension Color {
    // Keep secondary text readable over the translucent timer sheet in either appearance.
    static let focusTagDetail = Color(uiColor: .label).opacity(0.80)
}

extension TimerStore {
    func tagColor(for id: String?) -> Color {
        switch id {
        case "work": return .blue
        case "study": return .mint
        case "reading": return .orange
        case nil: return .gray
        default:
            // Projects are appended to the archive. Resolve the ID against that full
            // order, including archived projects, even when viewing a filtered period.
            let all = tags
            guard let index = all.firstIndex(where: { $0.id == id }) else { return .gray }
            let slot = index - FocusTag.builtIns.count
            let colors: [Color] = [.purple, .pink, .yellow, .cyan, .green, .indigo, .red]
            if colors.indices.contains(slot) { return colors[slot] }
            return Color(hue: (Double(slot) * 0.618034).truncatingRemainder(dividingBy: 1),
                         saturation: 0.56, brightness: 0.94)
        }
    }
}

struct FocusTagDot: View {
    let color: Color

    var body: some View {
        Circle().fill(color).frame(width: 9, height: 9).accessibilityHidden(true)
    }
}

struct FocusTagSheet: View {
    enum Target: Identifiable, Hashable {
        case next
        case session(String)

        var id: Self { self }
    }

    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var editor: ProjectEditor.Action?
    @State private var archiving: FocusTag?
    @State private var showingPricing = false
    @State private var saveFailed = false

    let target: Target

    private var canUseProjects: Bool { store.canUse(.projectInsights) }
    private var selectedID: String? {
        switch target {
        case .next: store.tag(for: store.selectedTagID)?.id
        case .session(let id): store.tag(for: store.history.sessions.last { $0.id == id }?.tagID)?.id
        }
    }

    var body: some View {
        let tags = store.tags
        let archived = tags.filter(\.isArchived)
        NavigationStack {
            List {
                Section {
                    row(nil)
                    ForEach(tags.filter { !$0.isArchived }) { tag in
                        row(tag)
                    }
                }
                Section {
                    Button {
                        store.tapFeedback()
                        if canUseProjects { editor = .create }
                        else { showingPricing = true }
                    } label: {
                        HStack {
                            Label("New tag", systemImage: "plus")
                            Spacer()
                            if !canUseProjects {
                                Text("Pro").font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.focusTagDetail)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("newProject")
                    .disabled(!canUseProjects && !pro.isConfigured)
                    if !canUseProjects && !pro.isConfigured {
                        Text("Solem Pro plans are unavailable in this build.")
                            .font(.footnote)
                            .foregroundStyle(Color.focusTagDetail)
                    }
                }
                if !archived.isEmpty {
                    Section {
                        ForEach(archived) { tag in
                            row(tag)
                        }
                    } header: {
                        Text("Archived").foregroundStyle(Color.focusTagDetail)
                    }
                }
                if let error = store.historyError {
                    Text(error).foregroundStyle(.red)
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Tags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
            }
            .navigationDestination(item: $editor) { action in
                ProjectEditor(action: action) { select($0.id) }
            }
            .confirmationDialog("Archive tag?", isPresented: Binding(
                get: { archiving != nil }, set: { if !$0 { archiving = nil } }
            ), titleVisibility: .visible, presenting: archiving) { project in
                Button("Archive", role: .destructive) {
                    if store.archiveProject(project.id) { store.tapFeedback() }
                    else { saveFailed = true }
                }
                Button("Cancel", role: .cancel) {}
            } message: { project in
                Text("“\(project.name)” will stay in your history and reports. You can restore it from Archived.")
            }
            .alert("Couldn’t save this change", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.historyError ?? String(localized: "Close the tag list and try again."))
            }
        }
        .tint(.primary)
        .presentationDetents(typeSize > .xLarge ? [.large] : [.height(480), .large])
        .presentationDragIndicator(.visible)
        .fullScreenCover(isPresented: $showingPricing) {
            PricingView(catalogRevision: ContentCatalog.current?.revision)
        }
    }

    private func row(_ tag: FocusTag?) -> some View {
        let selected = tag?.id == selectedID
        let locked = tag?.isBuiltIn == false && !canUseProjects
        let label = HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.body.weight(.semibold))
                .opacity(selected ? 1 : 0)
                .accessibilityHidden(true)
            FocusTagDot(color: store.tagColor(for: tag?.id))
            Text(tag?.displayName ?? String(localized: "Untagged"))
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])

        return HStack(spacing: 8) {
            if tag?.isArchived == true {
                label
            } else {
                Button {
                    if locked {
                        store.tapFeedback()
                        showingPricing = true
                    } else { select(tag?.id) }
                } label: {
                    label
                    if locked { Image(systemName: "lock.fill").font(.footnote) }
                }
                .buttonStyle(.plain)
                .disabled(locked && !pro.isConfigured)
                .accessibilityIdentifier("focusTag-\(tag?.id ?? "untagged")")
            }
            if let tag, tag.isArchived, canUseProjects {
                Button("Restore") {
                    if store.restoreProject(tag.id) { store.tapFeedback() }
                    else { saveFailed = true }
                }
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
                .accessibilityHint("Make this tag available for new sessions")
            } else if let tag, !tag.isBuiltIn, canUseProjects {
                Menu {
                    Button("Rename", systemImage: "pencil") { editor = .rename(tag) }
                    Button("Archive", systemImage: "archivebox", role: .destructive) { archiving = tag }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Manage \(tag.displayName)")
            }
        }
        .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16))
    }

    private func select(_ id: String?) {
        let saved: Bool
        switch target {
        case .next: saved = store.selectTag(id)
        case .session(let sessionID): saved = store.assignTag(id, to: sessionID)
        }
        if saved && store.historyError == nil {
            store.selectionFeedback()
            dismiss()
        } else { saveFailed = true }
    }
}

private struct ProjectEditor: View {
    enum Action: Hashable {
        case create
        case rename(FocusTag)

        var project: FocusTag? {
            if case .rename(let tag) = self { return tag }
            return nil
        }
    }

    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @State private var name: String
    let action: Action
    let onCreate: (FocusTag) -> Void

    init(action: Action, onCreate: @escaping (FocusTag) -> Void) {
        self.action = action
        self.onCreate = onCreate
        _name = State(initialValue: action.project?.name ?? "")
    }

    private var validName: String? { store.projectName(name, excluding: action.project?.id) }

    var body: some View {
        Form {
            Section {
                TextField("Tag name", text: $name)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(save)
            } footer: {
                if !store.canUse(.projectInsights) {
                    Text("Custom tags require Solem Pro.")
                        .foregroundStyle(Color.focusTagDetail)
                } else if let error = store.historyError {
                    Text(error).foregroundStyle(.red)
                } else if !name.isEmpty && validName == nil {
                    Text("Choose a unique name of 1 to 40 characters. Archived names are reserved.")
                        .foregroundStyle(Color.focusTagDetail)
                }
            }
        }
        .navigationTitle(action.project == nil ? "New tag" : "Rename tag")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(action.project == nil ? "Create" : "Save", action: save)
                    .disabled(validName == nil)
            }
        }
        .onAppear { focused = true }
    }

    private func save() {
        guard let validName else { return }
        switch action {
        case .create:
            if let project = store.createProject(named: validName) { onCreate(project) }
        case .rename(let tag):
            if store.renameProject(tag.id, to: validName) && store.historyError == nil {
                store.tapFeedback()
                dismiss()
            }
        }
    }
}
