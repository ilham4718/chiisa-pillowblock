Chiisa Pillow Block v0.13.0
==========================

Generator pillow block UCP / UCF / UCFL (FYH) untuk SketchUp 2018/2020/2025.
Menu: Extensions > Chiisa Pillow Block
Toolbar "Chiisa Pillow Block" langsung membuka panel.

ISI
  Satu komponen berisi beberapa grup:
    Base           dua kaki (sudut R5, slot stadium) + blok tengah
    Dome           rumah arch dengan dudukan bola (spherical seat)
    Nipple         grease nipple di puncak arch (bisa dimatikan)
    Bearing Outer  outer ring bola bearing UC (bisa dimatikan)
    Bearing Inner  inner ring + bore shaft
    Bearing Fill   penutup rongga antara inner dan outer ring
    Screw          2 set screw pada inner ring
    Shaft          stub shaft (opsional)

  Opsi di panel: insert bearing ON/OFF, shaft stub ON/OFF, nipple ON/OFF.

  UCF (flange 4 baut) memakai grup:
    Flange         pelat flange (palang + 4 pad sudut, tanpa boolean)
    Ribs           rusuk dari boss ke pad baut
    Boss           tabung boss + dudukan bearing
    Bearing Outer  outer ring bola bearing UC (bisa dimatikan)
    Bearing Inner  inner ring + bore shaft (asimetris, muka di x = 0)
    Bearing Fill   penutup rongga inner/outer ring
    Screw          2 set screw pada inner ring
    Shaft          stub shaft (opsional)

  UCFL (flange 2 baut) memakai SATU grup housing:
    Housing        pelat + boss + fillet, satu shell tertutup
    Bearing Outer  outer ring bola bearing UC (bisa dimatikan)
    Bearing Inner  inner ring + bore shaft (asimetris, muka di x = 0)
    Bearing Fill   penutup rongga inner/outer ring
    Screw          2 set screw pada inner ring
    Shaft          stub shaft (opsional)

SATUAN DAN ORIENTASI
  Semua mm, skala 1:1.
  Alas duduk di z = 0 (bidang bawah rata), pusat alas di (0,0,0).
  Sumbu shaft = X. Tinggi sumbu = H tepat di z = H (center height).
  Panjang alas L = arah Y, lebar alas A = arah X.

DATA
  Housing: FYH "Pillow Block Units" hal. 82-84 (dua lembar), UCP
  cylindrical bore with set screws, d 12-140 mm (metrik). Seri yang
  masuk: UCP201-218 dan UCP317-328 (27 unit). UCPX dan NCP tidak
  dimodelkan. Kolom yang dipakai:
    H, L, A, J, N, N1, H1, H2, B, S, Bolt Size, Mass.
  Bearing UC: d, D (OD), C (lebar outer ring), B, S. D dan C TIDAK ada di
  halaman itu; diambil dari tabel insert bearing UC standar dan ditandai
  "perlu verifikasi" sebagai atribut bearing_source.
  Mass katalog = berat unit lengkap (housing + bearing).

  UCF: FYH "4-Bolt Flange Units" hal. 114-115, d 25-70 mm pada lembar
  ini (25 unit: UCF201-215, UCF305-314). Kolom: L (sisi flange),
  A (kedalaman), J (jarak lubang), N (dia lubang baut), A1 (tebal
  flange), A0 (kedalaman total), B/S (bearing). A2 dari katalog tidak
  dipakai langsung (isinya ~ panjang boss di luar flange).

  UCFL: FYH "2-Bolt Flange Units" hal. 134-135, d 12-120 mm
  (36 unit: UCFL201-218, UCFL305-324). Kolom: H (panjang total),
  L (tinggi flange), A (kedalaman), J (jarak lubang), N (dia lubang
  baut), A1 (tebal flange), A2 (panjang boss), A0 (kedalaman total),
  B/S (bearing). UCFL321 memang tidak ada di katalog FYH.
  Dua lembar itu juga memuat seri FLX (medium duty) - tidak dimodelkan,
  sama seperti UCPX tidak dimodelkan di seri UCP.

  UCP201/202/203 memakai housing yang sama (P203), UCP204 = P204.
  Jadi jangan kaget kalau tiga unit punya bentuk housing identik.

GEOMETRI (v0.3)
  Tanpa boolean sama sekali (Group#subtract di SketchUp 2020 user rusak):
  - Dome dibangun sebagai loft mesh: profil arch di bidang YZ (setengah
    lingkaran + dinding vertikal), di-loft sepanjang X, dengan lubang
    bore dibuat langsung di ring mesh.
  - Bore = dudukan bola (radius D/2 + 0.5, lebar ~C+2) + relief silinder
    (radius D/2 + 1.5) sampai kedua muka.
  - Alas = DUA KAKI + blok tengah yang lebih sempit (sejajar muka rumah
    bearing), jadi ada step di sisi dalam kaki seperti katalog.
    Kaki: kotak A x (L/2 - y_pad) x H1, dua sudut luarnya rounded R5,
    dengan slot baut stadium (lebar N, panjang N1, memanjang searah L,
    ujung radius N/2).
    Blok tengah: lebar = kedalaman rumah, tinggi h_mid (lebih rendah
    dari kaki supaya bearing tidak menabrak).
  - Bearing = benda putar (revolve) di sumbu X.
  - Set screw = radial di inner ring, sudut 90/330, ukuran dari tabel UC:
      UCP201-204 : M5, 4 mm dari muka. Digeser 1 mm (dari 5 mm) karena
                   di 5 mm baut bertabrakan 0,5 mm dengan ring pengisi.
      UCP205-213 : M5, 5 mm dari muka, menonjol 4 mm.
      UCP214-217 : M12, 12 mm dari muka (= S2 di tabel UC), menonjol 8 mm.
      UCP218     : M12, 15 mm (S2 UC218).
      UCP317-319 : M16, 16 mm (S2 UC317/318 = 16).
      UCP320-322 : M18, 20 mm (S2 UC321 = 20).
      UCP324     : M18, 20 mm.
      UCP326-328 : M20, 22 mm.
    M8 bukan ukuran UC214 (M8 = UC207-209). Kalau S2 membuat baut
    menyentuh ring pengisi, posisi ditarik maju otomatis supaya sisa
    celah minimal 0,5 mm (terjadi di 318, 320, 321, 322).
  - Bearing Fill = ring antara inner dan outer ring, muka depannya
    rata dengan muka outer ring (tidak ada rongga).

  UCF (flange 4 baut), tanpa boolean juga:
  - Flange dasar setebal A1 = palang tengah + 4 pad sudut. Sudut luar
    = busur lobus: lingkaran berpusat di lubang baut yang menyinggung
    kedua tepi flange, radius R = L/2 - J/2.
  - Lubang tengah flange = radius D/2 + 0.8 (0,6 mm di dalam dinding
    boss supaya tidak ada bidang koinsiden).
  - Boss = tabung dengan diameter luar = J (jarak lubang baut, permintaan
    user), bore D/2 + 0.2, dari x = 0.5 sampai x = A.
  - Inner ring UC asimetris: muka depan rata dengan muka mounting
    (x = 0), lebar B, pusat bola di x = S (sesuai gambar katalog).
  - Rusuk X: pita (lollipop) dari boss ke lobus sudut. Lebar = diameter
    lobus = L - J, sisi menyinggung lobus, ujung = setengah lingkaran
    lobus yang sama dengan sudut flange (tanpa gap). Tebal A2 - A1
    di atas muka jendela (turun 0,4 mm ke dalam pelat).
  - Set screw diukur dari muka depan inner ring (x = B - jarak).

  UCFL (flange 2 baut), satu shell tanpa boolean/CDT:
  - Garis luar flange = hull (selubung cembung) dari tiga lingkaran:
    boss pusat R0 = L/2, dan dua kuping re = (H-J)/2 di y = +/-J/2.
    Sudut singgung theta = acos((R0-re)/J*2).
  - Satu vertex pool; batas (skeleton) dibuat sekali lalu dipakai
    bersama oleh cap sayap, annulus boss, dinding luar, lubang baut,
    dan bore. Tidak ada offset mikro, tidak ada shell terpisah.
  - Pelat sayap dipecah jadi 4 poligon sederhana (atas/bawah, kuping
    kanan/kiri) dengan dua slit di sumbu. Masing-masing ditriangulasi
    ear clipping biasa; tidak ada bridging lubang dan tidak ada CDT.
  - Muka belakang x=0: annulus boss (rb..R0) + 4 poligon sayap.
    Muka depan pelat x=A1: 4 poligon sayap dengan batas dalam rf
    (atau kaki bead, lihat di bawah). Puncak boss x=A2: annulus
    rb..R0. Bore dan lubang baut tembus.
  - Dinding boss luar: busur atas/bawah dari x=0 ke A2; busur sisi
    sayap dari puncak fillet ke A2. Dinding pelat hanya di outline
    (garis singgung + busur kuping) dari x=0 ke A1.
  - Fillet boss-flange: profil cekung seperempat lingkaran, dari
    (R0, A1+f) ke (rf, A1). f = 0.5 x (A2-A1), dibatasi jarak ke
    lubang baut/tangent (clearance 0.4 mm atau 1% R0). Kalau f < 0.3
    mm, fillet dimatikan supaya tidak ada sliver < 0.05 mm.
  - Bead tepi (punggungan): band di atas pelat, lebar total
    tf = 0.45 x (re-rh), profil trapesium t = 0..0.16tf (naik),
    0.16..0.62tf (puncak datar), 0.62tf..tf (turun ke A1).
    Tinggi hb = 0.45 x (A2-A1), dibatasi 0.6..2.2 mm (selalu di
    bawah puncak boss). Bead mulai di sudut alpha, yaitu tempat kaki
    bead lewat 1.2 mm di luar dasar fillet, jadi tidak bertabrakan
    dengan fillet. Ujungnya di-fade (smoothstep 6 mm) supaya menyatu
    ke pelat, bukan berhenti sebagai tangga.
  - Muka depan sayap memakai kaki bead sebagai batas luar; dinding
    pelat 0..A1 dibelah di titik potong bead supaya tidak ada
    T-junction. Kaki bead tetap >= 3.9 mm dari lubang baut.
  - Tepi luar pelat (x=0..A1 di outline) masih tajam; roundover tepi
    luar belum dimodelkan.
  - Winding diseragamkan lewat BFS antar-face, lalu volume dipaksa
    positif. Uji headless: watertight, tiap edge berarah tepat 1x,
    Euler = -4 (genus 3: bore + 2 lubang baut), volume M1 +/-0.5%.

DIMENSI TURUNAN (tidak ada di katalog - ASUMSI)
  1. Radius luar arch R2 = H2 - H.
  2. Dinding rumah vertikal, lebar 2*R2 (tanpa flare).
  3. Kedalaman dome = 0.82 * A (dibatasi A - 2).
  4. Tinggi alas tengah h_mid = min(H1 - 3, H - D/2 - 2.5), minimal 3.5.
  5. Batas kaki (y_pad) = R2 + 3, dibatasi J/2 - N1/2 - 2 supaya slot
     tidak keluar dari kaki.
  6. Dasar dome masuk 1 mm ke alas tengah (tidak ada bidang koinsiden).
  7. Proporsi ring bearing (r inner ring, r outer ring, seal) adalah
     perkiraan proporsional, bukan geometri manufaktur.
  8. UCFL: radius fillet boss f = 0.5 x (A2-A1) adalah asumsi coran;
     batas radialnya mengikuti ruang ke lubang baut dan garis singgung.
     Bukan angka katalog.
  9. UCFL: selisih massa model vs katalog -25%..-6% (housing sekarang
     lebih ringan karena tidak ada lagi boss/pelat yang bertumpuk).
     Massa katalog termasuk bearing; bearing model punya massa sendiri.

  Kalau salah satu proporsi kelihatan aneh di SketchUp, angka yang perlu
  digeser ada di Builder.params (data.rb tidak perlu diubah).

MASSA
  Massa model = volume mesh x massa jenis (housing 7.2, bearing 7.85
  g/cm3). UCP masih 5-22% lebih berat dari katalog; UCFL 0.13.0 justru
  0-25% lebih ringan karena boss/pelat tidak bertumpuk dan bead hanya
  menambah sekitar 0.5%. Massa hanya sanity check, jangan dipakai
  untuk lifting/rigging.

ATRIBUT KOMPONEN (chiisa_pillowblock)
  unit, shaft_d_mm, bolt_spacing_j_mm, bolt_size, bearing_od_mm,
  bearing_width_mm, mass_catalog_kg, mass_model_kg, source,
  bearing_source, version, type.
  UCP: center_height_h_mm, overall_height_h2_mm, base_length_l_mm,
       base_width_a_mm, base_thickness_h1_mm, slot_w_mm, slot_l_mm.
  UCF: flange_l_mm, flange_thickness_a1_mm, boss_length_a_mm,
       hole_dia_n_mm, overall_depth_a0_mm, housing_no.
  UCFL: flange_length_h_mm, flange_height_l_mm,
        flange_thickness_a1_mm, boss_length_a2_mm, boss_dia_mm,
        hole_dia_n_mm, overall_depth_a0_mm, housing_no.

UJI
  _test/test_builder.rb : 93 uji UCP. Tabel + 27 unit: bbox (A x L x H2),
                          watertight tiap grup, volume > 0, massa vs
                          katalog (toleransi 30%).
  _test/test_ucf.rb     : 83 uji. 25 unit UCF: bbox (B x L x L), volume
                          flange vs analitik, boss, set screw, watertight.
  _test/test_ucfl.rb    : 228 uji. 36 unit UCFL: bbox (B x H x L),
                          housing 1 grup, watertight, winding 1 arah,
                          Euler -4, volume M1 vs analitik, volume fillet,
                          tinggi bead + tambahan volume bead,
                          min edge/area, set screw.
  _test/test_main.rb    : 60 uji. Komponen, atribut, opsi, self test,
                          isi dialog. Pakai stub SketchUp.
  Menu Self Test        : uji tabel + geometri (tanpa SketchUp).
  Menu Build Test       : benar-benar membuat 7 komponen lalu menghapus.
  Runtime UI dan hasil visual tetap perlu dicek manual di SketchUp.

BATAS
  - Seri: UCP (2-bolt alas), UCF (4-bolt flange), UCFL (2-bolt flange).
    UCPX, UCFX, FLX, NCP belum masuk. UCF216-218 / UCF315-328 (lembar 2)
    belum ada PDF-nya. UCFL326/328 juga belum (tabel hal. 135 berhenti
    di UCFL324).
  - UCFL 0.13.0 sudah satu shell + fillet boss + bead tepi. Yang belum:
    roundover tepi luar (x=0..A1 di outline masih siku) dan blend bead
    ke fillet boss (sekarang di-fade ke pelat beberapa mm sebelum boss).
  - Flange UCF belum punya fillet coran di sambungan boss-flange.
  - Fillet coran (dome ke alas, leher bearing) tidak dimodelkan.
  - Bearing hanya bentuk luar; bola, sangkar, dan ulir tidak ada.
  - Set screw mengikuti tabel UC: M5 untuk 201-213, M12 untuk 214-218,
    M16/M18/M20 untuk 317-328. UC207-213 di katalog M8/M10, belum
    diikuti supaya tampilan 205 yang sudah disetujui user tidak berubah.
  - Belum ada marking cetak "P207" di sisi rumah.
  - Belum menempel otomatis ke shaft/pipe plugin lain.

RIWAYAT
  0.1.0  2026-11-30  rilis pertama: 17 unit, housing + bearing + shaft,
                     slot persegi memanjang sumbu shaft, alas bertingkat.
  0.2.0  2026-11-30  koreksi sesuai foto katalog: alas rata (tanpa relief
                     bawah), slot stadium (N x N1, searah L), dinding
                     rumah vertikal (bukan flare).
  0.3.0  2026-11-30  koreksi lagi: sudut kaki rounded R5, alas jadi
                     kaki + blok tengah (step sejajar rumah), set screw
                     M5x8 digeser ke muka depan bearing.
  0.4.0  2026-11-30  bola bearing 10 buah, rumah menempel rata ke kaki.
  0.5.0  2026-11-30  bola dihapus, rongga bearing ditutup ring pengisi,
                     blok tengah selebar kaki (tanpa ledge).
  0.6.0  2026-11-30  ring pengisi selebar outer ring (muka rata).
  0.7.0  2026-11-30  set screw radial lagi di inner ring, 5 mm dari muka,
                     menonjol 4 mm, sudut 90/330.
  0.8.0  2026-11-30  set screw per ukuran: 201-204 digeser ke 4 mm
                     (lepas ring pengisi), 214-217 M12 12 mm dari muka
                     (= S2 tabel UC).
  0.9.0  2026-11-30  tambah 10 ukuran dari lembar 2 (hal. 84):
                     UCP218 dan UCP317-328. Set screw M16/M18/M20
                     mengikuti ds UC, posisi otomatis dibatasi supaya
                     tidak menyentuh ring pengisi. Tanam baut dibatasi
                     supaya tidak menembus bore.
  0.10.0 2026-11-30  tipe UCF (flange 4 baut): 25 unit (UCF201-215,
                     UCF305-314) dari FYH hal. 114-115. Flange
                     dibangun dari palang + 4 pad (tanpa boolean),
                     boss tabung, inner ring UC asimetris (S).
  0.10.1 2026-11-30  diameter luar boss UCF = J (sebelumnya D/2 + 3,5
                     yang terlihat terlalu tipis). Toleransi massa UCF
                     dilonggarkan ke 60% karena flange + boss
                     dimodelkan pejal.
  0.10.2 2026-11-30  radius sudut flange = N + 5; muka X (4 rusuk
                     layang-layang dari pad pojok ke boss) timbul
                     A2 - A1 di atas muka jendela; toleransi massa UCF
                     jadi 70% (boss = J membuat model makin berat).
  0.10.3 2026-11-30  koreksi: radius sudut dihitung supaya jarak busur
                     ke lubang baut = 5 mm (konsisten semua ukuran);
                     rusuk X jadi pita lebar tetap (N + 10) dengan
                     ujung membulat, bukan layang-layang melebar.
  0.10.4 2026-11-30  ujung rusuk X dibuat persis busur sudut flange
                     (tanpa gap/kawah di pojok). Lebar rusuk otomatis
                     akar(2) x R, jadi ikut menyesuaikan per ukuran.
  0.10.5 2026-11-30  sudut flange proporsional ke lubang baut:
                     R = akar(2) x (N/2 + 5); lebar rusuk jadi N + 10
                     (tidak kurus lagi), ujung busur tetap = sisi rusuk.
  0.10.6 2026-11-30  offset +5 dibuang. Sudut = lobus (lingkaran pusat
                     lubang baut menyinggung kedua tepi, R = L/2 - J/2);
                     lebar rusuk = diameter lobus = L - J, ujungnya
                     setengah lingkaran lobus yang sama.
  0.11.0 2026-11-30  tipe UCFL (flange 2 baut): 36 unit (UCFL201-218,
                     UCFL305-324) dari FYH hal. 134-135. Garis luar =
                     hull boss (L/2) + kuping (H-J)/2; pelat dipecah
                     jadi cincin tengah + 2 annulus kuping; rusuk
                     lollipop ke pad baut; set screw per diameter shaft
                     (M5/M10/M12). UCFL321 tidak ada di katalog.
  0.11.1 2026-11-30  koreksi bentuk UCFL: bibir keliling (bead) + muka
                     sayap rata, pad baut tidak lagi dinaikkan, dan boss/
                     pelat tidak lagi terlihat sebagai part terpisah.
  0.12.0 2026-11-30  UCFL ditulis ulang jadi SATU shell housing (tanpa
                     boolean/CDT): skeleton + vertex pool, cap sayap
                     dengan slit, boss annulus, dinding, fillet boss
                     cekung. Grup Flange/Ribs/Boss diganti Housing.
                     Uji watertight, winding, Euler -4, volume M1.
                     Soft/hide edge di adapter SketchUp (M4).
  0.13.0 2026-11-30  Bead tepi (M2): band punggungan di atas pelat,
                     rantai hull ter-offset, profil trapesium, fade
                     6 mm di ujung, mulai di luar dasar fillet. Muka
                     depan sayap pakai kaki bead; dinding pelat
                     dibelah di titik potong bead (tanpa T-junction).
                     Opsi :bead => false untuk uji volume M1.




















