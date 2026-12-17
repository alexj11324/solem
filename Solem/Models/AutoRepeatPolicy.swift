/// The stored choice is independent of whether this timer can repeat now.
enum AutoRepeatPolicy {
    static func isActive(preferred: Bool, allowed: Bool, isFocus: Bool, isOpenEnded: Bool,
                         countdown: Double, nextFocus: Double?) -> Bool {
        guard preferred && allowed && !isOpenEnded else { return false }
        return isFocus ? countdown > 0 : (nextFocus ?? 0) > 0
    }
}
