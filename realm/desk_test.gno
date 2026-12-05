package paperdesk

import (
	"strings"
	"testing"

	"gno.land/p/nt/avl/v0"
)

var (
	owner  = address("g125em6arxsnj49vx35f0n0z34putv5ty3376fg5")
	feeder = address("g1juz2yxmdsa6audkp6ep9vfv80c8p5u76e03vvh")
	alice  = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	bob    = address("g1u7y667z64x2h7vc6fmpcprgey4ck233jaww9zq")
)

// NOTE: testing.SetRealm applies to the *current frame* only, so tests call
// it inline rather than through a helper.
func reset() {
	admin = owner
	paused = false
	maxStale = 48 * 3600
	feeders = avl.Tree{}
	series = avl.Tree{}
	players = avl.Tree{}
	handles = avl.Tree{}
	nextPosID = 1
}

// mustPanic runs f and fails the test unless it aborts. Gno's revive()
// also catches aborts that cross a realm boundary, which recover() cannot.
func mustPanic(t *testing.T, name string, f func()) {
	t.Helper()
	if revive(f) == nil {
		t.Fatalf("%s: expected panic", name)
	}
}

func setup(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(owner))
	ListSymbol(cross(cur), "BTC")
	AddFeeder(cross(cur), feeder)
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 100_000*Micro, "test")
}

func TestHappyPathLong(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	id := Open(cross(cur), "BTC", "long", 10_000, "breakout")
	if Equity(alice) != StartCash-fee(10_000*Micro) {
		t.Fatalf("equity after open: %d", Equity(alice))
	}
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 110_000*Micro, "test") // +10%
	if got := Equity(alice); got != StartCash+1_000*Micro-fee(10_000*Micro) {
		t.Fatalf("marked equity: %d", got)
	}
	testing.SetRealm(testing.NewUserRealm(alice))
	p := Close(cross(cur), id)
	if p != 1_000*Micro {
		t.Fatalf("pnl: %d", p)
	}
	want := StartCash + 1_000*Micro - 2*fee(10_000*Micro)
	if Equity(alice) != want {
		t.Fatalf("final equity %d want %d", Equity(alice), want)
	}
	a := mustAccount(alice)
	if a.Trades != 1 || a.Wins != 1 || len(a.Open) != 0 || len(a.Closed) != 1 {
		t.Fatalf("bookkeeping wrong: %+v", a)
	}
}

func TestShortLoss(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	id := Open(cross(cur), "BTC", "SHORT", 5_000, "fade")
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 140_000*Micro, "test") // +40% -> short loses 2,000
	testing.SetRealm(testing.NewUserRealm(alice))
	if p := Close(cross(cur), id); p != -2_000*Micro {
		t.Fatalf("pnl: %d", p)
	}
}

func TestAccessControl(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	mustPanic(t, "non-admin ListSymbol", func() { ListSymbol(cross(cur), "ETH") })
	mustPanic(t, "non-admin AddFeeder", func() { AddFeeder(cross(cur), alice) })
	mustPanic(t, "non-feeder PostPrice", func() { PostPrice(cross(cur), "BTC", 1*Micro, "x") })
	mustPanic(t, "trade before join", func() { Open(cross(cur), "BTC", "long", 1, "") })
	testing.SetRealm(testing.NewUserRealm(owner))
	TransferAdmin(cross(cur), alice)
	testing.SetRealm(testing.NewUserRealm(alice))
	ListSymbol(cross(cur), "ETH") // alice is admin now
}

func TestValidation(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(feeder))
	mustPanic(t, "zero price", func() { PostPrice(cross(cur), "BTC", 0, "x") })
	mustPanic(t, "huge price", func() { PostPrice(cross(cur), "BTC", MaxPrice+1, "x") })
	mustPanic(t, "unlisted symbol", func() { PostPrice(cross(cur), "NOPE", Micro, "x") })
	mustPanic(t, ">50% jump", func() { PostPrice(cross(cur), "BTC", 160_000*Micro, "x") })
	testing.SetRealm(testing.NewUserRealm(owner))
	mustPanic(t, "bad symbol", func() { ListSymbol(cross(cur), "btc") })
	mustPanic(t, "dup symbol", func() { ListSymbol(cross(cur), "BTC") })
	testing.SetRealm(testing.NewUserRealm(alice))
	mustPanic(t, "bad handle", func() { Join(cross(cur), "A!") })
	mustPanic(t, "short handle", func() { Join(cross(cur), "ab") })
	Join(cross(cur), "alice")
	mustPanic(t, "double join", func() { Join(cross(cur), "alice2") })
	testing.SetRealm(testing.NewUserRealm(bob))
	mustPanic(t, "handle taken", func() { Join(cross(cur), "alice") })
	Join(cross(cur), "bob")
	mustPanic(t, "bad side", func() { Open(cross(cur), "BTC", "sideways", 10, "") })
	mustPanic(t, "zero notional", func() { Open(cross(cur), "BTC", "long", 0, "") })
	mustPanic(t, "too big", func() { Open(cross(cur), "BTC", "long", 1_000_001, "") })
	mustPanic(t, "no cash", func() { Open(cross(cur), "BTC", "long", 100_000, "") })
	mustPanic(t, "note too long", func() { Open(cross(cur), "BTC", "long", 10, strings.Repeat("x", 141)) })
	mustPanic(t, "unknown position", func() { Close(cross(cur), 999) })
}

func TestPositionLimitAndStale(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	for i := 0; i < MaxPositions; i++ {
		Open(cross(cur), "BTC", "long", 100, "")
	}
	mustPanic(t, "11th position", func() { Open(cross(cur), "BTC", "long", 100, "") })
	// make the price stale by back-dating it
	v, _ := tget(&series, "BTC")
	v.(*Series).Points[0].Time -= 3 * 24 * 3600
	mustPanic(t, "stale close", func() { Close(cross(cur), 1) })
}

func TestPausedAndCannotCloseOthers(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	id := Open(cross(cur), "BTC", "long", 100, "")
	testing.SetRealm(testing.NewUserRealm(bob))
	Join(cross(cur), "bob")
	mustPanic(t, "bob closes alice's position", func() { Close(cross(cur), id) })
	testing.SetRealm(testing.NewUserRealm(owner))
	SetPaused(cross(cur), true)
	testing.SetRealm(testing.NewUserRealm(alice))
	mustPanic(t, "paused close", func() { Close(cross(cur), id) })
}

func TestHistoryCap(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(feeder))
	for i := 0; i < MaxHistory+30; i++ {
		PostPrice(cross(cur), "BTC", int64(100_000+i)*Micro, "t")
	}
	v, _ := tget(&series, "BTC")
	if n := len(v.(*Series).Points); n != MaxHistory {
		t.Fatalf("history len %d", n)
	}
}

func TestRender(cur realm, t *testing.T) {
	setup(cur, t)
	if !strings.Contains(Render(""), "_No players yet") {
		t.Fatalf("empty home render wrong")
	}
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	Open(cross(cur), "BTC", "long", 1_000, "line1\n# injected [x](javascript:alert(1))")
	testing.SetRealm(testing.NewUserRealm(bob))
	Join(cross(cur), "bob")
	Open(cross(cur), "BTC", "short", 2_000, "hedge")
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 105_000*Micro, "coingecko:bitcoin")

	home := Render("")
	if !strings.Contains(home, "[BTC]") || !strings.Contains(home, "$105000.00") {
		t.Fatalf("home missing price:\n%s", home)
	}
	// alice (long, up) must rank above bob (short, down)
	if strings.Index(home, "alice") > strings.Index(home, "bob") {
		t.Fatalf("leaderboard order wrong:\n%s", home)
	}
	u := Render("u/alice")
	if strings.Contains(u, "\n# injected") || !strings.Contains(u, `\# injected`) || strings.Contains(u, "[x](javascript") {
		t.Fatalf("note was not sanitised:\n%s", u)
	}
	if !strings.Contains(Render("s/BTC"), "low $") {
		t.Fatalf("symbol page missing chart")
	}
	for _, p := range []string{"rules", "u/nobody", "s/NOPE", "zzz"} {
		if Render(p) == "" {
			t.Fatalf("empty render for %q", p)
		}
	}
}
