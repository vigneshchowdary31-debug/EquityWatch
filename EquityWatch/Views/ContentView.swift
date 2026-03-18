import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = StockViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.stocks.isEmpty, viewModel.isLoading {
                    ProgressView("Loading NIFTY 50 stocks...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemGroupedBackground))
                } else if viewModel.stocks.isEmpty, let errorMessage = viewModel.errorMessage {
                    ContentUnavailableView {
                        Label("Unable to Load Stocks", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(errorMessage)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await viewModel.loadStocks()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List(viewModel.stocks) { stock in
                        NavigationLink(value: stock) {
                            StockRow(stock: stock)
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(.systemGroupedBackground),
                                Color(.secondarySystemGroupedBackground)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                    )
                    .refreshable {
                        await viewModel.loadStocks()
                    }
                }
            }
            .navigationTitle("EquityWatch")
            .navigationDestination(for: Stock.self) { stock in
                StockDetailView(stock: stock)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let lastUpdated = viewModel.lastUpdated {
                        Text(lastUpdated, format: .dateTime.hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .task {
            await viewModel.loadStocksIfNeeded()
        }
        .alert("Unable to Refresh", isPresented: refreshErrorBinding) {
            Button("OK", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var refreshErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil && !viewModel.stocks.isEmpty },
            set: { shouldShow in
                if !shouldShow {
                    viewModel.errorMessage = nil
                }
            }
        )
    }
}
