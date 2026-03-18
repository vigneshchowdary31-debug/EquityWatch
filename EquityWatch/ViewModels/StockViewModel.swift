import Combine
import Foundation

@MainActor
final class StockViewModel: ObservableObject {
    @Published private(set) var stocks: [Stock] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var lastUpdated: Date?

    private let service: StockServicing

    init(service: StockServicing = StockService()) {
        self.service = service
    }

    var hasLoadedStocks: Bool {
        !stocks.isEmpty
    }

    func loadStocksIfNeeded() async {
        guard !hasLoadedStocks else { return }
        await loadStocks()
    }

    func loadStocks() async {
        isLoading = true
        defer { isLoading = false }

        do {
            stocks = try await service.fetchStocks()
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            if stocks.isEmpty {
                stocks = []
            }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
