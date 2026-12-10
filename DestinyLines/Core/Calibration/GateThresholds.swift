// GENERATED FILE — do not edit by hand.
//
// Rewritten by `python3 Scripts/calibrate/sweep.py --write`. The provenance below is what
// makes these numbers defensible; a threshold without it is a guess (CLAUDE.md §6.2a).

import Foundation

/// Evidence behind a threshold. `calibrated == false` means the value is a placeholder
/// and MUST NOT ship to the App Store.
struct ThresholdProvenance {
    let calibrated: Bool
    let date: String?
    let model: String?
    let datasetSize: Int?
    let precision: Double?
    let recall: Double?
    let note: String
}

enum GateThresholds {

    /// Gate 1 — on-device hand detection. Deliberately PERMISSIVE: a false negative
    /// rejects a real palm and loses the user, while a false positive costs $0.0002 at
    /// Gate 3. Those costs are not symmetric (§6.2a step 5).
    static let gate1Confidence: Float = 0.30

    static let gate1Provenance = ThresholdProvenance(
        calibrated: false,
        date: nil,
        model: nil,
        datasetSize: nil,
        precision: nil,
        recall: nil,
        note: """
            PROVISIONAL — not calibrated. Awaiting the labelled evaluation set \
            (CLAUDE.md §14). Run Scripts/calibrate/sweep.py --write to replace this file.
            """
    )

    /// Gate 3 — server-side palm classifier, the STRICT gate. Mirrored in
    /// workers/src/lib/thresholds.ts, which the Edge Function actually reads;
    /// both files are written by the same sweep so they cannot drift.
    static let gate3Confidence: Double = 0.75

    static let gate3Provenance = ThresholdProvenance(
        calibrated: false,
        date: nil,
        model: nil,
        datasetSize: nil,
        precision: nil,
        recall: nil,
        note: """
            PROVISIONAL — not calibrated. Awaiting the labelled evaluation set \
            (CLAUDE.md §14). Run Scripts/calibrate/sweep.py --write to replace this file.
            """
    )

    /// True when every gate threshold carries measured evidence. Asserted by the test
    /// suite so an uncalibrated build cannot quietly reach release.
    static var allCalibrated: Bool {
        gate1Provenance.calibrated && gate3Provenance.calibrated
    }
}
