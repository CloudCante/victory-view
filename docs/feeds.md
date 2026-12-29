# Feed notes · December 29, 2026

ESPN is an unofficial dependency. Recheck samples with python tool/feeds.py. For the two NBA examples run dart tool/check.dart. Tests use fixtures without network access.

Base URL https://site.api.espn.com/apis/site/v2/sports/

- basketball/nba/scoreboard?dates=YYYYMMDD supplies events[].competitions[0]. Use the ESPN schedule date. Confirm the event in other time zones.
- basketball/nba/summary?event=ID supplies header.competitions[0].status.type, competitors[].team.id, competitors[].score, and boxscore.players[].statistics[]. Match keys[] to athletes[].stats[] by position. Use athlete.id for identity. Fallback clock uses plays[-1].clock.displayValue and period.number.
- basketball/nba/teams/ID/roster supplies athletes[] for scheduled games. A current roster does not guarantee participation.
- MIN at DEN 401910210 returned 26 players. Jokic had 32 PTS, 7 REB, 2 AST and 4 made threes. ORL at CHA 401910212 returned pregame roster entries including Miller 4433287. Live NBA latency remains untested.

## Supported conditions

Full game over/under for player points, rebounds, assists, blocks, steals, made threes and points + rebounds + assists. Three-point makes use the first field of threePointFieldGoalsMade-threePointFieldGoalsAttempted. PRA requires all three values. Team score supports over/under. Spread compares selected team score minus opponent score plus signed handicap against zero. Missing and DNP remain unknown. Final snapshots are cached and later stat corrections are not automatically fetched. No period splits, custom settlement rules or odds.

## Other feeds sampled, currently disabled

| Path | Observed | Next validation |
| --- | --- | --- |
| basketball/mens-college-basketball | Live 401918095 had NBA-like keys | Compare final and overtime |
| football/nfl and football/college-football | Passing, rushing, receiving groups with passingYards, rushingYards and receptions | Merge groups by athlete ID |
| soccer/eng.1 | Pregame rosters | Verify shots, saves and regulation scores on completed examples |
| baseball/mlb | Batting and pitching groups with hits, homeRuns and strikeouts | Separate hitter and pitcher roles |
| hockey/nhl | Pregame sample lacked player columns | Verify shots and goalie saves during play |
| tennis/atp | Probe returned HTTP 400 | Identify valid event structure before supporting aces or sets |

Use an explicit catalog tied to verified fields. Scraping market names would not establish coverage, period rules or participation. Keep unsupported options hidden.
