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
		{fmtPrice(97_123_456_000), "$97123.456"},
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
