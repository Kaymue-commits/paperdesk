package paperdesk

import "testing"

func TestReturnAndPnl(t *testing.T) {
	// +10% on a 1,000 USD long
	if got := pnl(Long, 1_000*Micro, 100*Micro, 110*Micro); got != 100*Micro {
		t.Fatalf("long +10%%: got %d", got)
	}
	// short profits when price falls
	if got := pnl(Short, 1_000*Micro, 100*Micro, 90*Micro); got != 100*Micro {
		t.Fatalf("short -10%%: got %d", got)
	}
	// loss is floored at the collateral
	if got := pnl(Long, 1_000*Micro, 100*Micro, 0); got != -1_000*Micro {
		t.Fatalf("long -100%%: got %d", got)
	}
	if got := pnl(Short, 1_000*Micro, 100*Micro, 400*Micro); got != -1_000*Micro {
		t.Fatalf("short +300%% must floor at -notional: got %d", got)
	}
	// largest allowed inputs must not overflow: entry=1 micro-USD, exit=MaxPrice
	if got := pnl(Long, MaxNotional, 1, MaxPrice); got != MaxNotional/Micro*MaxReturnPPM {
		t.Fatalf("clamped long gain: %d", got)
	}
	if got := pnl(Short, MaxNotional, 1, MaxPrice); got != -MaxNotional {
		t.Fatalf("short against max move: %d", got)
	}
	if got := pnl(Short, MaxNotional, MaxPrice, 1); got != MaxNotional/Micro*(1_000_000-1) && got <= 0 {
		t.Fatalf("short max gain: %d", got)
	}
	// fractional dollars keep their precision: +10% on 0.5 USD = 0.05 USD
	if got := pnl(Long, 500_000, 100*Micro, 110*Micro); got != 50_000 {
		t.Fatalf("fractional notional: %d", got)
	}
}

func TestFee(t *testing.T) {
	if got := fee(10_000 * Micro); got != 5*Micro {
		t.Fatalf("fee: got %d", got)
	}
}

func TestAbsPPM(t *testing.T) {
	if absPPM(150, 100) != 500_000 || absPPM(50, 100) != 500_000 {
		t.Fatalf("absPPM wrong")
	}
}

func TestFormat(t *testing.T) {
	cases := []struct {
		got, want string
	}{
		{fmtUSD(1_234_567_890_000), "$1,234,567.89"},
		{fmtUSD(-5_500_000), "-$5.50"},
		{fmtUSD(0), "$0.00"},
		{fmtPrice(97_123_456_000), "$97,123.456"},
		{fmtPrice(1_500_000), "$1.50"},
		{fmtPrice(123), "$0.000123"},
		{fmtPct(12_345), "1.23%"},
		{fmtPct(-500_000), "-50.00%"},
	}
	for _, c := range cases {
		if c.got != c.want {
			t.Fatalf("got %q want %q", c.got, c.want)
		}
	}
}

// TestPnlInvariants sweeps entry/exit/notional combinations and checks the
// properties the realm relies on: no overflow, loss floored at collateral,
// long and short are mirror images, monotonic in the exit price.
func TestPnlInvariants(t *testing.T) {
	entries := []int64{1, 7, 1_000, Micro, 123_456_789, 50_000 * Micro, MaxPrice}
	exits := []int64{1, 2, 999, Micro, 99_999_999, 50_000 * Micro, 200_000 * Micro, MaxPrice}
	notionals := []int64{Micro, 12_345_678, 1_000 * Micro, 99_999 * Micro, MaxNotional}
	for _, n := range notionals {
		for _, e := range entries {
			if pnl(Long, n, e, e) != 0 || pnl(Short, n, e, e) != 0 {
				t.Fatalf("flat price must give zero pnl (n=%d e=%d)", n, e)
			}
			for _, x := range exits {
				l, s := pnl(Long, n, e, x), pnl(Short, n, e, x)
				if l < -n || s < -n {
					t.Fatalf("loss beyond collateral n=%d e=%d x=%d l=%d s=%d", n, e, x, l, s)
				}
				if x >= e && l < 0 || x <= e && l > 0 {
					t.Fatalf("long sign wrong n=%d e=%d x=%d l=%d", n, e, x, l)
				}
				if l > -n && s > -n && l+s != 0 {
					t.Fatalf("long/short not mirrored n=%d e=%d x=%d l=%d s=%d", n, e, x, l, s)
				}
			}
		}
	}
	// monotonic in exit for a fixed entry and notional
	var last int64 = -1 << 62
	for x := int64(1); x <= 400; x++ {
		p := pnl(Long, 1_000*Micro, 200*Micro, x*Micro)
		if p < last {
			t.Fatalf("pnl not monotonic at exit %d", x)
		}
		last = p
	}
}

func TestFmtAgeAndSignedPct(t *testing.T) {
	cases := map[int64]string{-5: "0s", 0: "0s", 59: "59s", 60: "1m", 3599: "59m", 3600: "1h 0m", 5*3600 + 12*60: "5h 12m", 86400: "1d 0h", 3*86400 + 4*3600: "3d 4h"}
	for in, want := range cases {
		if got := fmtAge(in); got != want {
			t.Fatalf("fmtAge(%d)=%q want %q", in, got, want)
		}
	}
	if fmtSignedPct(12_345) != "+1.23%" || fmtSignedPct(-12_345) != "-1.23%" || fmtSignedPct(0) != "0.00%" {
		t.Fatalf("fmtSignedPct wrong")
	}
}

func TestSeriesChange(t *testing.T) {
	s := &Series{Symbol: "X"}
	if _, _, ok := s.change(); ok {
		t.Fatalf("empty series has no change")
	}
	s.add(Point{Time: 0, Price: 100 * Micro})
	s.add(Point{Time: 3600, Price: 110 * Micro})
	if ppm, span, ok := s.change(); !ok || ppm != 100_000 || span != 3600 {
		t.Fatalf("short history: %d %d %v", ppm, span, ok)
	}
	s.add(Point{Time: 90_000, Price: 120 * Micro}) // 25 h after the first point
	if ppm, span, ok := s.change(); !ok || ppm != 90_909 || span != 86_400 {
		t.Fatalf("24h reference: %d %d %v", ppm, span, ok)
	}
}

func TestSparkAndNegativeZero(t *testing.T) {
	pts := []Point{{Price: 1}, {Price: 2}, {Price: 3}, {Price: 4}, {Price: 5}, {Price: 6}, {Price: 7}, {Price: 8}}
	if got := spark(pts, 8); got != "▁▂▃▄▅▆▇█" {
		t.Fatalf("spark %q", got)
	}
	if got := spark(pts, 2); got != "▁█" {
		t.Fatalf("spark window %q", got)
	}
	if got := spark([]Point{{Price: 5}, {Price: 5}}, 5); got != "▄▄" {
		t.Fatalf("flat spark %q", got)
	}
	if spark(nil, 5) != "" {
		t.Fatalf("empty spark")
	}
	if fmtPct(-40) != "0.00%" || fmtSignedPct(-99) != "0.00%" || fmtPct(-100) != "-0.01%" {
		t.Fatalf("negative zero: %q %q %q", fmtPct(-40), fmtSignedPct(-99), fmtPct(-100))
	}
}
