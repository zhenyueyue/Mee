import Foundation
import HealthKit

/// Apple 健康（HealthKit）读写管理器
final class HealthKitManager {
    static let shared = HealthKitManager()
    private let healthStore = HKHealthStore()
    private init() {}

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    /// 请求读写权限（体能训练记录、活动能量、心率与睡眠恢复读取）
    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }

        let typesToShare: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]
        let typesToRead: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .restingHeartRate)!,
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        ]

        do {
            try await healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead)
            return true
        } catch {
            return false
        }
    }

    /// 将完成的力量训练写入 Apple Health
    func saveStrengthWorkout(durationMinutes: Double, estimatedCalories: Double) async {
        guard isAvailable else { return }
        let endDate = Date()
        let startDate = endDate.addingTimeInterval(-durationMinutes * 60)

        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor

        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: startDate)
            if let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) {
                let energyQuantity = HKQuantity(unit: .kilocalorie(), doubleValue: estimatedCalories)
                let sample = HKCumulativeQuantitySample(
                    type: energyType,
                    quantity: energyQuantity,
                    start: startDate,
                    end: endDate
                )
                try await builder.addSamples([sample])
            }
            try await builder.endCollection(at: endDate)
            _ = try await builder.finishWorkout()
        } catch {
            // 未授权或设备不支持时静默跳过
        }
    }
}
