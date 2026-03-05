import SwiftUI
import FirebaseAuth
import StoreKit



struct ContentView: View {
    @EnvironmentObject var userManager: UserManager
    @StateObject private var companionPoints = CompanionPoints() // Instantiate the Points class
    @State private var selectedPointsAmount: Int = 0 // Track the selected points amount
    
    @StateObject private var iapManager = IAPManager() // Our IAP manager (see below)

    @State private var selectedProduct: SKProduct? = nil

    
    let pointOptions: [Int: String] = [
          5_000: "$4.99",
      ]
    
    // Mapping from product id to point amount
        let productMapping: [String: Int] = [
            "points_5000": 5000
        ]
    
    var body: some View {
        if userManager.isSignedIn {
            NavigationView {
                VStack {
                    // Top toolbar with Logout and Generate Token icons
                    HStack {
                        // Generate Token button on the top left
                        VStack {
                            Button(action: {
                                userManager.createTokenOnServer()
                            }) {
                                Image(systemName: "arrow.clockwise.circle")
                                    .resizable()
                                    .frame(width: 24, height: 24)
                                    .foregroundColor(.blue)
                            }
                            Text("Refresh Token")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        // Logout button on the top right
                        VStack {
                            Button(action: {
                                userManager.signOut()
                            }) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .resizable()
                                    .frame(width: 24, height: 24)
                                    .foregroundColor(.red)
                            }
                            Text("Logout")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding([.leading, .trailing, .top])
                    
                    Spacer() // Push content to the center
                    
                    // Points display UI
                    VStack {
                        Text("Current Points")
                            .font(.headline)
                            .padding()
                        
                        Text("\(companionPoints.points)")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                            .padding()
                            .onDisappear {
                                // Stop listening when the view disappears
                                companionPoints.stopListening()
                            }
                    }
                    
                    Spacer()
                    
//                    // Horizontal row of buttons for selecting points
//                    HStack(spacing: 10) {
//                        ForEach(pointOptions.keys.sorted(), id: \.self) { amount in
//                            Button(action: {
//                                selectedPointsAmount = amount // Update the selected points amount
//                            }) {
//                                VStack {
//                                    Text("\(amount) pts")
//                                        .font(.headline)
//                                    if let price = pointOptions[amount] {
//                                        Text(price)
//                                            .font(.caption)
//                                    }
//                                }
//                                .padding()
//                                .background(
//                                    RoundedRectangle(cornerRadius: 10)
//                                        .fill(selectedPointsAmount == amount ? Color.blue : Color.gray.opacity(0.3))
//                                )
//                                .foregroundColor(.white)
//                            }
//                        }
//                    }
//                    .padding()
//                    
//                    // Add points button
//                    Button(action: {
//                        companionPoints.addPoints(amount: selectedPointsAmount)
//                    }) {
//                        Text(selectedPointsAmount != 0 ? "Add \(selectedPointsAmount) points":"Select amount above")
//                            .font(.headline)
//                            .padding()
//                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.green))
//                            .foregroundColor(.white)
//                    }
//                    .padding()
//                    .disabled(selectedPointsAmount == 0)

                    
                    Spacer()
                                 // IN APP PURCHASE SECTION, USE ONCE IN APP PRODUCTS ARE APPROVED AND READY TO USE.
//                    // IAP Offers: Horizontal scroll view that displays each product's point value and localized price.
                    if iapManager.products.isEmpty {
                        ProgressView("Loading offers...")
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(iapManager.products, id: \.productIdentifier) { product in
                                    let pointsValue = productMapping[product.productIdentifier] ?? 0
                                    Button(action: {
                                        selectedProduct = product
                                    }) {
                                        VStack {
                                            Text("\(pointsValue) pts")
                                                .font(.headline)
                                            Text(product.localizedPrice)
                                                .font(.caption)
                                        }
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(selectedProduct?.productIdentifier == product.productIdentifier ? Color.blue : Color.gray.opacity(0.3))
                                        )
                                        .foregroundColor(.white)
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                    
                    // Purchase button
                    Button(action: {
                        if let product = selectedProduct {
                            // Call your IAP purchase flow
                            iapManager.purchase(product: product)
                        }
                    }) {
                        Text(selectedProduct != nil ? "Buy \(productMapping[selectedProduct!.productIdentifier] ?? 0) Points" : "Select an Offer Above")
                            .font(.headline)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.green))
                            .foregroundColor(.white)
                    }
                    .padding()
                    .disabled(selectedProduct == nil)
                    
                    // Navigation link for configuring pet images
                    NavigationLink(destination: PetView()) {
                        Text("Pet View")
                            .font(.headline)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.blue))
                            .foregroundColor(.white)
                    }
                    .padding()
                    
                    // Navigation link for configuring pet images
                    NavigationLink(destination: CompanionAppStateSelectionView()) {
                        Text("Configure Pet Images")
                            .font(.headline)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.blue))
                            .foregroundColor(.white)
                    }
                    .padding()
                    
                    NavigationLink(destination: ShopView()) {
                                      Text("Go to Shop")
                                          .font(.headline)
                                          .padding()
                                          .background(Color.blue)
                                          .foregroundColor(.white)
                                          .cornerRadius(10)
                                  }
                }
                .padding()
                .onAppear {
                    companionPoints.tryListenForPoints()
                    iapManager.fetchProducts()
                }
                .navigationTitle("Home")
            }
        } else {
            SignInView() // Show the sign-in screen
                .environmentObject(userManager)
        }
    }
}
#Preview {
    ContentView()
}

extension SKProduct {
    var localizedPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = priceLocale
        return formatter.string(from: price) ?? "\(price)"
    }
}

extension UIApplication {
    func endEditing() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
