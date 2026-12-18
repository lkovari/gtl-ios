# Changelog

## [Unreleased]

### Fixed

- The maximum speed on a saved track no longer comes from a single GPS reading. An invalid chip speed is not treated as stopped, so the track is not pinned in place while the vehicle is still moving, and a position jump no longer copies that one reading into the maximum. The saved maximum is the median of neighbouring segment speeds and is recalculated when a track is opened, including tracks already stored on the phone.
