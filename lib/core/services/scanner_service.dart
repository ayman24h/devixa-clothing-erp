/// Hardware barcode scanner input detection service (USB Keyboard-Wedge emulation).
class ScannerService {
  /// Evaluates elapsed duration between keystrokes to detect high-speed hardware barcode scanner input.
  bool isLikelyScan(Duration betweenKeystrokes) {
    return betweenKeystrokes.inMilliseconds < 30;
  }
}

