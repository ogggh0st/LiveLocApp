import SwiftUI

struct SubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var persistence = DataPersistence.shared
    @State private var selectedTier: SubscriptionTier = .essential
    @State private var showingPurchase = false
    @State private var showingRestore = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.yellow, .orange],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("LiveLoc Premium")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        Text("Unlock unlimited location spoofing")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 8)

                    // Current status
                    CurrentSubscriptionCard()

                    // Tier comparison
                    TierComparisonView(selectedTier: $selectedTier)

                    // Features detail
                    FeaturesDetailView(tier: selectedTier)

                    // Purchase button
                    PurchaseButton(tier: selectedTier) {
                        showingPurchase = true
                    }

                    // Restore purchases
                    Button("Restore Purchases") {
                        showingRestore = true
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.blue)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .navigationTitle("Subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Purchase \(selectedTier.rawValue)", isPresented: $showingPurchase) {
                Button("Cancel", role: .cancel) {}
                Button("Confirm") {
                    // In a real app, this would trigger StoreKit purchase
                    processPurchase(for: selectedTier)
                }
            } message: {
                Text("This would integrate with StoreKit for actual purchases. For demo purposes, this simulates a successful purchase.")
            }
            .alert("Restore Purchases", isPresented: $showingRestore) {
                Button("Cancel", role: .cancel) {}
                Button("Restore") {
                    // Simulate restore
                }
            } message: {
                Text("This would restore previous App Store purchases.")
            }
        }
    }

    private func processPurchase(for tier: SubscriptionTier) {
        let expiry = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
        let newSub = UserSubscription(
            tier: tier,
            expiryDate: expiry,
            usedHoursThisMonth: 0,
            autoRenew: true
        )
        persistence.updateSubscription(newSub)
    }
}

struct CurrentSubscriptionCard: View {
    @StateObject private var persistence = DataPersistence.shared

    var body: some View {
        let sub = persistence.subscription

        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Plan")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(sub.tier.rawValue)
                        .font(.system(size: 22, weight: .bold))
                }
                Spacer()
                if sub.isActive {
                    Label("Active", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.green)
                } else {
                    Label("Expired", systemImage: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                }
            }

            Divider()

            HStack(spacing: 24) {
                StatItem(
                    icon: "calendar",
                    value: sub.expiryDate.formatted(date: .abbreviated, time: .omitted),
                    label: "Expires"
                )
                if let hours = sub.remainingHours {
                    StatItem(
                        icon: "hourglass",
                        value: "\(Int(hours))h",
                        label: "Remaining"
                    )
                } else {
                    StatItem(
                        icon: "infinity",
                        value: "∞",
                        label: "Unlimited"
                    )
                }
                StatItem(
                    icon: sub.autoRenew ? "checkmark.circle.fill" : "xmark.circle.fill",
                    value: sub.autoRenew ? "On" : "Off",
                    label: "Auto-Renew"
                )
            }
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct StatItem: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.blue)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TierComparisonView: View {
    @Binding var selectedTier: SubscriptionTier

    var body: some View {
        VStack(spacing: 16) {
            Text("Choose Your Plan")
                .font(.system(size: 18, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                TierCard(tier: .essential, isSelected: selectedTier == .essential) {
                    selectedTier = .essential
                }
                TierCard(tier: .unlimited, isSelected: selectedTier == .unlimited) {
                    selectedTier = .unlimited
                }
            }
        }
    }
}

struct TierCard: View {
    let tier: SubscriptionTier
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text(tier.rawValue)
                        .font(.system(size: 20, weight: .bold))
                    Text(tier.monthlyPrice + "/month")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(isSelected ? .white : .primary)
                    if let hours = tier.monthlyHours {
                        Text("\(hours)h/month included")
                            .font(.caption)
                            .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                    } else {
                        Text("Unlimited hours")
                            .font(.caption)
                            .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                    }
                }

                VStack(spacing: 8) {
                    ForEach(tier.features, id: \.self) { feature in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(isSelected ? .white : .green)
                            Text(feature)
                                .font(.system(size: 13))
                                .foregroundColor(isSelected ? .white.opacity(0.9) : .primary)
                            Spacer()
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(
                isSelected ?
                LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing) :
                LinearGradient(colors: [Color(.systemBackground), Color(.systemBackground)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.clear : Color(.separator), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: isSelected ? .blue.opacity(0.3) : .clear, radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct FeaturesDetailView: View {
    let tier: SubscriptionTier

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(tier.rawValue) Features")
                .font(.system(size: 18, weight: .bold))

            FeatureRow(icon: "bolt.fill", title: "Instant Teleport", description: "Jump to any location worldwide in seconds", included: true)
            FeatureRow(icon: "arrow.uturn.backward.circle.fill", title: "Real Return", description: "One tap to restore your actual GPS location", included: true)
            FeatureRow(icon: "star.fill", title: "Favorites & History", description: "Save and quickly access frequent locations", included: true)

            if tier == .unlimited {
                FeatureRow(icon: "point.topleft.down.curvedto.point.bottomright.forward.fill", title: "Movement Routes", description: "Create multi-point routes with custom speeds", included: true)
                FeatureRow(icon: "calendar.badge.clock", title: "Scheduled Departures", description: "Auto-teleport or start routes at set times", included: true)
                FeatureRow(icon: "car.fill", title: "Vehicle Circuits", description: "Car, yacht, and aircraft movement patterns", included: true)
                FeatureRow(icon: "crown.fill", title: "Premium POIs", description: "Exclusive landmarks and points of interest", included: true)
            } else {
                FeatureRow(icon: "point.topleft.down.curvedto.point.bottomright.forward.fill", title: "Movement Routes", description: "Create multi-point routes with custom speeds", included: false)
                FeatureRow(icon: "calendar.badge.clock", title: "Scheduled Departures", description: "Auto-teleport or start routes at set times", included: false)
                FeatureRow(icon: "car.fill", title: "Vehicle Circuits", description: "Car, yacht, and aircraft movement patterns", included: false)
                FeatureRow(icon: "crown.fill", title: "Premium POIs", description: "Exclusive landmarks and points of interest", included: false)
            }
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    let included: Bool

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(included ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(included ? .green : .gray)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: included ? "checkmark.circle.fill" : "lock.fill")
                .font(.system(size: 20))
                .foregroundColor(included ? .green : .gray)
        }
    }
}

struct PurchaseButton: View {
    let tier: SubscriptionTier
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "crown.fill")
                Text("Get \(tier.rawValue) — \(tier.monthlyPrice)/month")
                    .font(.system(size: 17, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(
                    colors: tier == .unlimited ? [.purple, .blue] : [.blue, .blue.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .foregroundColor(.white)
            .shadow(color: (tier == .unlimited ? Color.purple : Color.blue).opacity(0.4), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
    }
}