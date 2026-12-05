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
	maxStale = DefaultMaxStale
	feed = nil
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
	if !strings.Contains(home, "[BTC]") || !strings.Contains(home, "$105,000.00") {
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

// skip moves chain time forward by about secs seconds (5 s per block) and
// restores the caller identity, which SkipHeights resets.
func skip(secs int64, as address) {
	testing.SkipHeights(secs / 5)
	testing.SetRealm(testing.NewUserRealm(as))
}

func TestStaleBlocksTradingUntilFreshPrice(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	id := Open(cross(cur), "BTC", "long", 100, "")
	skip(maxStale+60, alice)
	mustPanic(t, "open on stale price", func() { Open(cross(cur), "BTC", "long", 100, "") })
	mustPanic(t, "close on stale price", func() { Close(cross(cur), id) })
	if !strings.Contains(Render(""), "STALE") {
		t.Fatalf("home should flag the stale price")
	}
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 101_000*Micro, "test")
	testing.SetRealm(testing.NewUserRealm(alice))
	Close(cross(cur), id) // fresh again
}

func TestJumpGuardRearmsAfterOutage(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(feeder))
	mustPanic(t, "jump inside window", func() { PostPrice(cross(cur), "BTC", 200_000*Micro, "x") })
	skip(JumpWindow+60, feeder)
	PostPrice(cross(cur), "BTC", 200_000*Micro, "after outage") // accepted: feeders were down > 24 h
	mustPanic(t, "guard armed again", func() { PostPrice(cross(cur), "BTC", 400_001*Micro, "x") })
}

func TestActivityFeedAndTotals(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	id := Open(cross(cur), "BTC", "long", 500, "n")
	Close(cross(cur), id)
	if len(feed) != 3 {
		t.Fatalf("feed len %d", len(feed))
	}
	if p, o, c := totals(); p != 1 || o != 0 || c != 1 {
		t.Fatalf("totals %d %d %d", p, o, c)
	}
	home := Render("")
	for _, want := range []string{"alice joined the desk", "alice opened long BTC $500.00", "alice closed long BTC", "$help&func=Join"} {
		if !strings.Contains(home, want) {
			t.Fatalf("home missing %q:\n%s", want, home)
		}
	}
	for i := 0; i < MaxFeed+10; i++ {
		logEvent("x")
	}
	if len(feed) != MaxFeed {
		t.Fatalf("feed not capped: %d", len(feed))
	}
}

func TestEquityWithSeveralPositions(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(owner))
	ListSymbol(cross(cur), "ETH")
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "ETH", 2_000*Micro, "test")
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "alice")
	Open(cross(cur), "BTC", "long", 10_000, "") // +10% -> +1,000
	Open(cross(cur), "ETH", "short", 4_000, "") // ETH -5% -> +200
	Open(cross(cur), "BTC", "short", 2_000, "") // BTC +10% -> -200
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrice(cross(cur), "BTC", 110_000*Micro, "test")
	PostPrice(cross(cur), "ETH", 1_900*Micro, "test")
	fees := fee(10_000*Micro) + fee(4_000*Micro) + fee(2_000*Micro)
	want := StartCash + 1_000*Micro + 200*Micro - 200*Micro - fees
	if got := Equity(alice); got != want {
		t.Fatalf("equity %d want %d", got, want)
	}
	if rank, total := rankOf(mustAccount(alice)); rank != 1 || total != 1 {
		t.Fatalf("rank %d/%d", rank, total)
	}
	if !strings.Contains(Render("u/alice"), "Rank: **#1** of 1") {
		t.Fatalf("player page missing rank")
	}
}

func TestAdminConfigAndPause(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(owner))
	mustPanic(t, "stale too small", func() { SetMaxStaleSeconds(cross(cur), 59) })
	mustPanic(t, "stale too large", func() { SetMaxStaleSeconds(cross(cur), 31*24*3600) })
	SetMaxStaleSeconds(cross(cur), 3600)
	if maxStale != 3600 {
		t.Fatalf("maxStale not set")
	}
	mustPanic(t, "bad feeder address", func() { AddFeeder(cross(cur), address("nope")) })
	RemoveFeeder(cross(cur), feeder)
	testing.SetRealm(testing.NewUserRealm(feeder))
	mustPanic(t, "removed feeder", func() { PostPrice(cross(cur), "BTC", 101_000*Micro, "x") })
	testing.SetRealm(testing.NewUserRealm(owner))
	PostPrice(cross(cur), "BTC", 101_000*Micro, "admin may post")
	SetPaused(cross(cur), true)
	testing.SetRealm(testing.NewUserRealm(alice))
	mustPanic(t, "join while paused", func() { Join(cross(cur), "alice") })
	if Admin() != owner {
		t.Fatalf("Admin() wrong")
	}
}

func TestReadOnlyHelpersForUnknowns(t *testing.T) {
	reset()
	if p, ts := LatestPrice("NOPE"); p != 0 || ts != 0 {
		t.Fatalf("unknown symbol should give zeros")
	}
	if Equity(alice) != 0 {
		t.Fatalf("unknown player equity should be 0")
	}
}

func TestPostPricesBatch(cur realm, t *testing.T) {
	setup(cur, t)
	testing.SetRealm(testing.NewUserRealm(owner))
	ListSymbol(cross(cur), "ETH")
	testing.SetRealm(testing.NewUserRealm(feeder))
	PostPrices(cross(cur), "BTC:101000000000,ETH:2000000000", "batch")
	if p, _ := LatestPrice("BTC"); p != 101_000*Micro {
		t.Fatalf("BTC %d", p)
	}
	if p, _ := LatestPrice("ETH"); p != 2_000*Micro {
		t.Fatalf("ETH %d", p)
	}
	// an invalid pair aborts the whole transaction on-chain
	mustPanic(t, "unlisted symbol in batch", func() { PostPrices(cross(cur), "BTC:102000000000,NOPE:1", "x") })
	mustPanic(t, "empty price", func() { PostPrices(cross(cur), "BTC:", "x") })
	mustPanic(t, "no colon", func() { PostPrices(cross(cur), "BTC", "x") })
	mustPanic(t, "non digit", func() { PostPrices(cross(cur), "BTC:1e9", "x") })
	mustPanic(t, "negative", func() { PostPrices(cross(cur), "BTC:-5", "x") })
	mustPanic(t, "overlong number", func() { PostPrices(cross(cur), "BTC:99999999999999999999999", "x") })
	testing.SetRealm(testing.NewUserRealm(alice))
	mustPanic(t, "non-feeder batch", func() { PostPrices(cross(cur), "BTC:101000000000", "x") })
}
