import bf2.Mission.Missions;

class Main {
	static function main() {
		Missions.add("HXTa_con", new TarisCloneWars());
		Missions.add("HXTb_con", new TarisCivilWar());
		Missions.ready();
	}
}
