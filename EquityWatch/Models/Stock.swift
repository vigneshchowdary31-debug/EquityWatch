import Foundation

struct Stock: Identifiable, Hashable, Sendable {
    let id: String
    let symbol: String
    let displaySymbol: String
    let name: String
    let currentPrice: Double?
    let changePercent: Double?
    let open: Double?
    let dayHigh: Double?
    let dayLow: Double?
    let previousClose: Double?
    let volume: Double?
    let marketCap: Double?
    let fiftyTwoWeekHigh: Double?
    let fiftyTwoWeekLow: Double?
    let trailingPE: Double?
    let dividendYield: Double?

    nonisolated init(
        id: String,
        symbol: String,
        displaySymbol: String,
        name: String,
        currentPrice: Double?,
        changePercent: Double?,
        open: Double?,
        dayHigh: Double?,
        dayLow: Double?,
        previousClose: Double?,
        volume: Double?,
        marketCap: Double?,
        fiftyTwoWeekHigh: Double?,
        fiftyTwoWeekLow: Double?,
        trailingPE: Double?,
        dividendYield: Double?
    ) {
        self.id = id
        self.symbol = symbol
        self.displaySymbol = displaySymbol
        self.name = name
        self.currentPrice = currentPrice
        self.changePercent = changePercent
        self.open = open
        self.dayHigh = dayHigh
        self.dayLow = dayLow
        self.previousClose = previousClose
        self.volume = volume
        self.marketCap = marketCap
        self.fiftyTwoWeekHigh = fiftyTwoWeekHigh
        self.fiftyTwoWeekLow = fiftyTwoWeekLow
        self.trailingPE = trailingPE
        self.dividendYield = dividendYield
    }
}
