import Foundation
import StoreKit
import SwiftUI

class IAPManager: NSObject, ObservableObject, SKProductsRequestDelegate {
    @Published var products: [SKProduct] = []
    
    // List of product identifiers for the point offers.
    let productIDs: Set<String> = [
        "points_5000"
    ]
    
    func fetchProducts() {
        let request = SKProductsRequest(productIdentifiers: productIDs)
        request.delegate = self
        request.start()
    }
    
    func purchase(product: SKProduct) {
        // Implement your purchase flow here using StoreKit
        // For example, you could use SKPaymentQueue.default().add(payment)
        // and handle the transaction in SKPaymentTransactionObserver methods.
        let payment = SKPayment(product: product)
        SKPaymentQueue.default().add(payment)
    }
    
    // MARK: - SKProductsRequestDelegate
    func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        DispatchQueue.main.async {
            self.products = response.products
        }
    }
}
