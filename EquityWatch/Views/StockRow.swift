import SwiftUI

struct StockRow: View {
    let stock: Stock

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(stock.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(stock.displaySymbol)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            VStack(alignment: .trailing, spacing: 6) {
                Text(AppFormatters.currency(stock.currentPrice))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(AppFormatters.signedPercent(stock.changePercent))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.changeColor(for: stock.changePercent))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }
}
