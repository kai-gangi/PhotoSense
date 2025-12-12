import Foundation

enum CleanCounters {
    private static func key(_ category: CleanCategory) -> String {
        "counter_" + category.rawValue
    }

    static func get(_ category: CleanCategory) -> Int {
        UserDefaults.standard.integer(forKey: key(category))
    }

    static func set(_ category: CleanCategory, _ value: Int) {
        UserDefaults.standard.set(value, forKey: key(category))
    }

    static func increment(_ category: CleanCategory) {
        let k = key(category)
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: k) + 1, forKey: k)
    }

    static func decrement(_ category: CleanCategory) {
        let k = key(category)
        let old = UserDefaults.standard.integer(forKey: k)
        UserDefaults.standard.set(max(0, old - 1), forKey: k)
    }
}
