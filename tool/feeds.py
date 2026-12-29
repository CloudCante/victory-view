"""Read-only feed inspection. No tickets or device information sent."""
import json
import urllib.request
from concurrent.futures import ThreadPoolExecutor

base = "https://site.api.espn.com/apis/site/v2/sports/"

def get(route):
    with urllib.request.urlopen(base+route,timeout=12) as response:
        return json.load(response)

def probe(league):
    try:
        events=get(league+"/scoreboard")["events"]
        event=next((e for e in events if e["status"]["type"]["completed"]),events[0])
        data=get(league+"/summary?event="+event["id"])
        groups=data.get("boxscore",{}).get("players",[{}]) or [{}]
        print(league,event["id"],event["status"]["type"]["state"],"rosters" in data,[(s.get("name"),s.get("keys",[])[:12]) for s in groups[0].get("statistics",[])][:3])
    except Exception as exc:
        print(league,exc)

if __name__=="__main__":
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(probe,["basketball/nba","basketball/mens-college-basketball","football/nfl","football/college-football","soccer/eng.1","baseball/mlb","hockey/nhl","tennis/atp"]))
    nba="basketball/nba/"
    for game in ("401910210","401910212"):
        data=get(nba+"summary?event="+game)
        print(game,data['header']['competitions'][0]['status'],list(data))
        for team in data['header']['competitions'][0]['competitors']:
            roster=get(nba+"teams/"+team["id"]+"/roster")
            print(team["id"],roster["athletes"][0]["displayName"])
