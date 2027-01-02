# Dinder

Swipe restaurants with someone, and find out where you both want to eat.

**Website:** [ryan-shah.github.io/dinder](https://ryan-shah.github.io/dinder/)

One person hosts a session and picks the area and filters. The other joins with a code. Both swipe
the same deck, and the app tells you when you match.

<p>
  <img src="designs/ui/png/HomeLight.png" width="200" alt="Home screen with two overlapping plates">
  <img src="designs/ui/png/SwipeLight.png" width="200" alt="Swipe card for an invented noodle restaurant">
  <img src="designs/ui/png/MatchLight.png" width="200" alt="You matched screen">
</p>

Design mockups with invented restaurants.

**Status:** you can play the whole flow on the web and Android, with made-up places and a
simulated partner. Real restaurants and real partners come in Phase 4. This is a from-scratch restart
of a 2020 prototype.

| Phase | Scope | Status |
|---|---|---|
| 0 | Repo reset and product spec | Done |
| 1 | UI design: direction, screens, tokens | Done |
| 2 | Flutter scaffold, CI, Places data check | Done |
| 3 | Swipe flow on fake data | Done |
| 4 | Live backend (Firebase) | In progress |
| 5 | Polish and friends release | Planned |
| 6 | Store release and extras | Later |

- Product and technical design: [`designs/DESIGN.md`](designs/DESIGN.md)
- Screens, colors and type: [`designs/ui/`](designs/ui/README.md)
- Contributor and agent workflow: [`CLAUDE.md`](CLAUDE.md)
- Tasks are tracked with [beads](https://github.com/gastownhall/beads): run `bd ready`
