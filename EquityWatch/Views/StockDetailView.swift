import SwiftUI

struct StockDetailView: View {
    let stock: Stock

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard

                LazyVGrid(columns: columns, spacing: 12) {
                    MetricCard(title: "Open", value: AppFormatters.currency(stock.open))
                    MetricCard(title: "High", value: AppFormatters.currency(stock.dayHigh))
                    MetricCard(title: "Low", value: AppFormatters.currency(stock.dayLow))
                    MetricCard(title: "Previous Close", value: AppFormatters.currency(stock.previousClose))
                    MetricCard(title: "Volume", value: AppFormatters.volumeInLakhs(stock.volume))
                    MetricCard(title: "Market Cap", value: AppFormatters.marketCapInCrores(stock.marketCap))
                    MetricCard(title: "52W High", value: AppFormatters.currency(stock.fiftyTwoWeekHigh))
                    MetricCard(title: "52W Low", value: AppFormatters.currency(stock.fiftyTwoWeekLow))
                    MetricCard(title: "P/E Ratio", value: AppFormatters.number(stock.trailingPE))
                    MetricCard(title: "Dividend Yield", value: AppFormatters.percent(stock.dividendYield))
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(stock.displaySymbol)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(stock.name)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)

            Text("\(stock.displaySymbol) • NSE")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(alignment: .lastTextBaseline, spacing: 12) {
                Text(AppFormatters.currency(stock.currentPrice))
                    .font(.system(size: 34, weight: .bold, design: .rounded))

                Text(AppFormatters.signedPercent(stock.changePercent))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppColors.changeColor(for: stock.changePercent))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(AppColors.changeColor(for: stock.changePercent).opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct MetricCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}
