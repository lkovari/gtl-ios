# Changelog

## [Unreleased]

### Added

- Every row of Offline maps can install a map file that is already on the phone, also without a network. The file is checked first: a damaged file, a map of another region, or one that does not fit is refused.
- When a map server's certificate has expired, the row says so and can open the same HTTPS address in Safari. A certificate with any other fault is a plain connection error.

### Changed

- Download errors name the real reason instead of a general message.
- Maps are copied and unpacked off the main thread, and the row shows that the map is being installed.

### Fixed

- A failed download or import no longer deletes the map that was already installed.
- A map file with an impossible size in its header, or a zip with a damaged file list, no longer crashes the app.
- A Turistautak zip repacked on a Mac or with a folder inside installs correctly, and a failed one leaves no unpacked files behind.
- Replacing the map in use shows the new map at once.
- The maximum speed on a saved track no longer comes from a single GPS reading. An invalid chip speed is not treated as stopped, so the track is not pinned in place while the vehicle is still moving, and a position jump no longer copies that one reading into the maximum. The saved maximum is the median of neighbouring segment speeds and is recalculated when a track is opened, including tracks already stored on the phone.
