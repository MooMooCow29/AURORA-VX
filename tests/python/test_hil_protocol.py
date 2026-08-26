from __future__ import annotations

from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "host" / "python"))

from aurora_protocol import Frame, MSG_HEARTBEAT, StreamParser, crc16_ccitt_false  # noqa: E402


class ProtocolTests(unittest.TestCase):
    def test_known_crc(self):
        self.assertEqual(crc16_ccitt_false(b"123456789"), 0x29B1)

    def test_chunked_round_trip(self):
        raw = Frame(MSG_HEARTBEAT, sequence=77, tick=88, payload=b"abc").encode()
        parser = StreamParser()
        frames = []
        for chunk in (b"noise", raw[:3], raw[3:11], raw[11:]):
            frames.extend(parser.feed(chunk))
        self.assertEqual(len(frames), 1)
        self.assertEqual(frames[0].sequence, 77)
        self.assertEqual(frames[0].tick, 88)
        self.assertEqual(frames[0].payload, b"abc")

    def test_crc_corruption_rejected(self):
        raw = bytearray(Frame(MSG_HEARTBEAT, sequence=1).encode())
        raw[-1] ^= 1
        parser = StreamParser()
        self.assertEqual(parser.feed(raw), [])
        self.assertEqual(parser.crc_errors, 1)


if __name__ == "__main__":
    unittest.main()
