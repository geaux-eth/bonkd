# Tournaments (user, Nov 30; not built yet)

- A tournament is a clean slate. The user sets its rules per tournament.
- BASIC tournament (the default): nothing a player has earned or bought carries in. Every player plays the same game:
  - no hard mode (already live: hardMode() is off while tour.live),
  - no beaten-the-game perks (Apple Juice rings at the start, later weapons in Booster's pool from level 1, skipped chapter scenes),
  - no owned store supers in Booster's pool.
- Other tournament types can allow some of those things on purpose, which gives players a reason to earn them outside tournaments.
- Server today: table tournaments (id, title, prize, starts_at, ends_at, legend, legend_name); tournament_board() ranks waffle_runs inside the window. No tournament has ever been created.
- Entering (user, Nov 30): a tournament is its own separate thing. A player ENTERS it and plays tournament runs; their normal runs keep all their perks and supers.
- Tournament waffles (user): they count only toward winning that tournament. By default they do NOT go to the regular waffle total, wallet or all-time leaderboard (the user may decide otherwise per tournament: a "game time decision"). Prizes are paid when it ends, then normal play resumes.
- To build: a rules jsonb column on tournaments (e.g. {"hard":false,"perks":false,"supers":false,"waffles_count":false}, basic = all false), returned by tournament_board; a tournament run mode in the game (Enter tournament) that applies the rules and banks its waffles to a separate tournament_runs table (not waffle_runs / waffle_board); tournament_board ranks tournament_runs; a prize payout step at the end. hardMode() should check "this is a tournament run" instead of tour.live once the run mode exists.

## Lives in tournaments (user, Dec 18)
- Extra lives cost 2,000 waffles in every tournament unless that tournament sets its own price (LIFE_COST.tour in the game, buy_life p_mode 'tour' on the server).
