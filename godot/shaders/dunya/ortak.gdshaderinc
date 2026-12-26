// Gündüz dünyası ortak parçaları: pişmiş gölge (COLOR.a), uzaklık pusu yok (motor sisi kullanılır)
uniform float golge_uzak = 85.0; // canlı gölgenin bittiği uzaklık
float pisik(float a, float uzak) { // canlı gölge bölgesinin dışında pişmiş gölge devreye girer
	return mix(1.0, mix(0.36, 1.0, a), smoothstep(golge_uzak * 0.72, golge_uzak * 0.98, uzak));
}
