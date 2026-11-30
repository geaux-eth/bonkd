# Tournaments (user, Nov 30; not built yet)

- A tournament is a clean slate. The user sets its rules per tournament.
- BASIC tournament (the default): nothing a player has earned or bought carries in. Every player plays the same game:
  - no hard mode (already live: hardMode() is off while tour.live),
  - no beaten-the-game perks (Apple Juice rings at the start, later weapons in Booster's pool from level 1, skipped chapter scenes),
  - no owned store supers in Booster's pool.
- Other tournament types can allow some of those things on purpose, which gives players a reason to earn them outside tournaments.
- Server today: table tournaments (id, title, prize, starts_at, ends_at, legend, legend_name); tournament_board() ranks waffle_runs inside the window. No tournament has ever been created.
- To build: a rules jsonb column on tournaments (e.g. {"hard":false,"perks":false,"supers":false}, basic = all false), returned by tournament_board; the game applies it to tournament runs. Open question for the user: is a tournament something a player ENTERS (a separate tournament run, normal runs keep their perks), or does every run during the window count (today's board)?
