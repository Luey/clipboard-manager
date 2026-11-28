import Foundation
import Combine

final class PickerModel: ObservableObject {
    let store: ClipboardStore

    @Published var query = "" {
        didSet { if query != oldValue { selectedID = filtered.first?.id } }
    }
    @Published var selectedID: UUID?
    /// Bumped each time the picker opens so the view can re-focus the search field.
    @Published var focusToken = 0

    private var cancellable: AnyCancellable?

    init(store: ClipboardStore) {
        self.store = store
        // Re-publish store changes so views observing the model refresh too.
        cancellable = store.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
    }

    var filtered: [ClipboardItem] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? store.items : store.items.filter { $0.matches(q) }
    }

    var selected: ClipboardItem? {
        let list = filtered
        return list.first { $0.id == selectedID } ?? list.first
    }

    func reset() {
        query = ""
        selectedID = store.items.first?.id
        focusToken += 1
    }

    func move(_ delta: Int) {
        let list = filtered
        guard !list.isEmpty else { return }
        let current = list.firstIndex { $0.id == selected?.id } ?? 0
        let next = min(max(current + delta, 0), list.count - 1)
        selectedID = list[next].id
    }

    func item(at index: Int) -> ClipboardItem? {
        let list = filtered
        return list.indices.contains(index) ? list[index] : nil
    }

    func deleteSelected() {
        guard let item = selected else { return }
        let list = filtered
        let index = list.firstIndex { $0.id == item.id } ?? 0
        store.delete(item)
        let remaining = filtered
        selectedID = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
    }
}
