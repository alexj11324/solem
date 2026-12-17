@main
struct AutoRepeatPolicyCheck {
    static func main() {
        let timed = 25.0 * 60
        func active(_ preference: Bool, allowed: Bool = true, focus: Bool = true,
                    openEnded: Bool = false, countdown: Double = timed, next: Double? = nil) -> Bool {
            AutoRepeatPolicy.isActive(preferred: preference, allowed: allowed, isFocus: focus,
                                      isOpenEnded: openEnded, countdown: countdown, nextFocus: next)
        }
        precondition(!active(false), "Opting out stops repetition")
        precondition(!active(true, allowed: false), "An unavailable feature cannot change timer behavior")
        precondition(!active(true, countdown: 0), "A ready unlimited timer cannot repeat")
        precondition(!active(true, openEnded: true), "Changing the next duration does not repeat an open-ended session")
        precondition(active(true), "The same enabled preference works when a timed session starts")
        precondition(active(true, focus: false, next: timed), "An automatic break has a finite next focus")
        precondition(!active(true, focus: false), "A standalone break cannot auto-start without a finite next focus")
        precondition(!active(true, focus: false, next: 0), "An unlimited next focus is not scheduled")
        print("8 auto-repeat policy checks passed")
    }
}
