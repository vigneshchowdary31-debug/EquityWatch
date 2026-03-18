import Foundation

protocol StockServicing: Sendable {
    func fetchStocks() async throws -> [Stock]
}

struct StockService: StockServicing, Sendable {
    private let session: URLSession
    private let maxConcurrency: Int

    nonisolated(unsafe) private static let nseBaseURL = URL(string: "https://www.nseindia.com")!
    nonisolated(unsafe) private static let browserUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Safari/537.36"

    nonisolated init(session: URLSession = StockService.makeSession(), maxConcurrency: Int = 4) {
        self.session = session
        self.maxConcurrency = maxConcurrency
    }

    nonisolated func fetchStocks() async throws -> [Stock] {
        try await bootstrapSessionIfNeeded()
        let definitions = try await fetchNifty50Universe()
        return try await fetchStocks(for: definitions)
    }

    private nonisolated func fetchStocks(for definitions: [TrackedStockDefinition]) async throws -> [Stock] {
        var stocks: [Stock] = []

        for batch in definitions.chunked(into: maxConcurrency) {
            let batchStocks = try await withThrowingTaskGroup(of: Stock.self) { group in
                for definition in batch {
                    group.addTask {
                        try await fetchStock(for: definition)
                    }
                }

                var results: [Stock] = []
                for try await stock in group {
                    results.append(stock)
                }
                return results
            }

            stocks.append(contentsOf: batchStocks)
        }

        let sortOrder = Dictionary(uniqueKeysWithValues: definitions.enumerated().map { ($1.displaySymbol, $0) })
        return stocks.sorted { lhs, rhs in
            (sortOrder[lhs.displaySymbol] ?? .max) < (sortOrder[rhs.displaySymbol] ?? .max)
        }
    }

    private nonisolated func fetchStock(for definition: TrackedStockDefinition) async throws -> Stock {
        async let quote = fetchQuote(symbol: definition.displaySymbol)
        async let tradeInfo = fetchTradeInfo(symbol: definition.displaySymbol)

        let quotePayload = try await quote
        let tradePayload = try await tradeInfo

        let currentPrice = quotePayload.priceInfo.lastPrice?.value
        let previousClose = quotePayload.priceInfo.previousClose?.value
        let changePercent: Double? = {
            guard let currentPrice, let previousClose, previousClose != 0 else { return nil }
            return ((currentPrice - previousClose) / previousClose) * 100
        }()

        return Stock(
            id: "\(definition.displaySymbol).NS",
            symbol: "\(definition.displaySymbol).NS",
            displaySymbol: definition.displaySymbol,
            name: quotePayload.metadata.companyName ?? quotePayload.info.companyName ?? definition.name,
            currentPrice: currentPrice,
            changePercent: changePercent,
            open: quotePayload.priceInfo.open?.value,
            dayHigh: quotePayload.priceInfo.intraDayHighLow?.max?.value,
            dayLow: quotePayload.priceInfo.intraDayHighLow?.min?.value,
            previousClose: previousClose,
            volume: tradePayload.marketDeptOrderBook?.tradeInfo?.totalTradedVolume?.value,
            marketCap: tradePayload.marketDeptOrderBook?.tradeInfo?.totalMarketCap?.value,
            fiftyTwoWeekHigh: quotePayload.priceInfo.weekHighLow?.max?.value,
            fiftyTwoWeekLow: quotePayload.priceInfo.weekHighLow?.min?.value,
            trailingPE: quotePayload.metadata.pdSymbolPe?.value,
            dividendYield: nil
        )
    }

    private nonisolated func bootstrapSessionIfNeeded(forceRefresh: Bool = false) async throws {
        let existingCookies = session.configuration.httpCookieStorage?.cookies ?? []
        guard forceRefresh || existingCookies.isEmpty else { return }

        guard let url = URL(string: "/get-quotes/equity?symbol=RELIANCE", relativeTo: Self.nseBaseURL) else {
            throw StockServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue(Self.browserUserAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw StockServiceError.sessionBootstrapFailed
        }
    }

    private nonisolated func fetchNifty50Universe() async throws -> [TrackedStockDefinition] {
        guard var components = URLComponents(url: Self.nseBaseURL.appending(path: "/api/equity-stockIndices"), resolvingAgainstBaseURL: true) else {
            throw StockServiceError.invalidURL
        }

        components.queryItems = [URLQueryItem(name: "index", value: "NIFTY 50")]

        guard let url = components.url else {
            throw StockServiceError.invalidURL
        }

        let data = try await fetchData(
            url: url,
            refererPathAndQuery: "/market-data/live-equity-market?symbol=NIFTY%2050",
            allowRetry: true
        )

        do {
            let response = try JSONDecoder().decode(NSEIndexResponse.self, from: data)
            let definitions = response.data
                .filter { $0.symbol != nil && $0.symbol != "NIFTY 50" }
                .compactMap { item -> TrackedStockDefinition? in
                    guard let symbol = item.symbol else { return nil }
                    return TrackedStockDefinition(
                        displaySymbol: symbol,
                        name: item.meta?.companyName ?? item.identifier ?? symbol
                    )
                }

            guard !definitions.isEmpty else {
                throw StockServiceError.universeUnavailable
            }

            return definitions
        } catch {
            throw StockServiceError.decodingFailed(error)
        }
    }

    private nonisolated func fetchQuote(symbol: String) async throws -> NSEQuoteResponse {
        guard var components = URLComponents(url: Self.nseBaseURL.appending(path: "/api/quote-equity"), resolvingAgainstBaseURL: true) else {
            throw StockServiceError.invalidURL
        }

        components.queryItems = [URLQueryItem(name: "symbol", value: symbol)]

        guard let url = components.url else {
            throw StockServiceError.invalidURL
        }

        let data = try await fetchData(
            url: url,
            refererPathAndQuery: "/get-quotes/equity?symbol=\(symbol)",
            allowRetry: true
        )

        do {
            return try JSONDecoder().decode(NSEQuoteResponse.self, from: data)
        } catch {
            throw StockServiceError.decodingFailed(error)
        }
    }

    private nonisolated func fetchTradeInfo(symbol: String) async throws -> NSETradeInfoResponse {
        guard var components = URLComponents(url: Self.nseBaseURL.appending(path: "/api/quote-equity"), resolvingAgainstBaseURL: true) else {
            throw StockServiceError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "symbol", value: symbol),
            URLQueryItem(name: "section", value: "trade_info")
        ]

        guard let url = components.url else {
            throw StockServiceError.invalidURL
        }

        let data = try await fetchData(
            url: url,
            refererPathAndQuery: "/get-quotes/equity?symbol=\(symbol)",
            allowRetry: true
        )

        do {
            return try JSONDecoder().decode(NSETradeInfoResponse.self, from: data)
        } catch {
            throw StockServiceError.decodingFailed(error)
        }
    }

    private nonisolated func fetchData(
        url: URL,
        refererPathAndQuery: String,
        allowRetry: Bool = false
    ) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue(Self.browserUserAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("no-cache", forHTTPHeaderField: "Pragma")
        request.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")
        request.setValue(makeRefererURL(from: refererPathAndQuery).absoluteString, forHTTPHeaderField: "Referer")
        request.setValue("same-origin", forHTTPHeaderField: "Sec-Fetch-Site")
        request.setValue("cors", forHTTPHeaderField: "Sec-Fetch-Mode")
        request.setValue("empty", forHTTPHeaderField: "Sec-Fetch-Dest")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw StockServiceError.invalidResponse
        }

        if allowRetry, [401, 403].contains(httpResponse.statusCode) {
            try await bootstrapSessionIfNeeded(forceRefresh: true)
            return try await fetchData(url: url, refererPathAndQuery: refererPathAndQuery, allowRetry: false)
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw StockServiceError.httpStatus(httpResponse.statusCode)
        }

        return data
    }

    private nonisolated func makeRefererURL(from pathAndQuery: String) -> URL {
        if let url = URL(string: pathAndQuery, relativeTo: Self.nseBaseURL) {
            return url
        }

        return Self.nseBaseURL
    }

    private nonisolated static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        configuration.httpCookieAcceptPolicy = .always
        configuration.httpShouldSetCookies = true
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.httpCookieStorage = HTTPCookieStorage.shared
        return URLSession(configuration: configuration)
    }
}

enum StockServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case decodingFailed(Error)
    case sessionBootstrapFailed
    case universeUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The NSE URL could not be created."
        case .invalidResponse:
            return "NSE returned an unexpected response."
        case .httpStatus(let statusCode):
            return "NSE returned an error (\(statusCode)). Please try again."
        case .decodingFailed(let error):
            return "The NSE data could not be read. \(error.localizedDescription)"
        case .sessionBootstrapFailed:
            return "Unable to start an NSE session."
        case .universeUnavailable:
            return "Unable to load the NIFTY 50 constituents from NSE."
        }
    }
}

private struct NSEIndexResponse: Decodable, Sendable {
    let data: [NSEIndexConstituent]
}

private struct NSEIndexConstituent: Decodable, Sendable {
    let symbol: String?
    let identifier: String?
    let meta: NSEIndexMeta?
}

private struct NSEIndexMeta: Decodable, Sendable {
    let companyName: String?
}

private struct NSEQuoteResponse: Decodable, Sendable {
    let info: NSEInfo
    let metadata: NSEMetadata
    let priceInfo: NSEPriceInfo
}

private struct NSEInfo: Decodable, Sendable {
    let companyName: String?
}

private struct NSEMetadata: Decodable, Sendable {
    let companyName: String?
    let pdSymbolPe: FlexibleDouble?
}

private struct NSEPriceInfo: Decodable, Sendable {
    let lastPrice: FlexibleDouble?
    let previousClose: FlexibleDouble?
    let open: FlexibleDouble?
    let intraDayHighLow: NSERange?
    let weekHighLow: NSERange?
}

private struct NSERange: Decodable, Sendable {
    let min: FlexibleDouble?
    let max: FlexibleDouble?
}

private struct NSEMarketDepth: Decodable, Sendable {
    let tradeInfo: NSETradeInfo?
}

private struct NSETradeInfo: Decodable, Sendable {
    let totalTradedVolume: FlexibleDouble?
    let totalMarketCap: FlexibleDouble?
}

private struct NSETradeInfoResponse: Decodable, Sendable {
    let marketDeptOrderBook: NSEMarketDepth?
}

private struct FlexibleDouble: Decodable, Sendable {
    let value: Double?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let doubleValue = try? container.decode(Double.self) {
            value = doubleValue
            return
        }

        if let intValue = try? container.decode(Int.self) {
            value = Double(intValue)
            return
        }

        if let stringValue = try? container.decode(String.self) {
            let sanitized = stringValue.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            value = sanitized.isEmpty || sanitized == "-" ? nil : Double(sanitized)
            return
        }

        value = nil
    }
}
