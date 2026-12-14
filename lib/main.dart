import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:mediapipe_vision/mediapipe_vision.dart';

extension FirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

void main() => runApp(const PTABCApp());

class PTABCApp extends StatelessWidget {
  const PTABCApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sistem Absensi PT ABC',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF1765AD)),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF3F6FB)),
        home: const AttendanceHome(),
      );
}

String dateKey([DateTime? d]) =>
    DateFormat('yyyy-MM-dd').format(d ?? DateTime.now());
String timeKey([DateTime? d]) =>
    DateFormat('HH:mm:ss').format(d ?? DateTime.now());
String displayDate([DateTime? d]) =>
    DateFormat('dd/MM/yyyy').format(d ?? DateTime.now());
String makeId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';

class Employee {
  String kode, nama, divisi, jabatan, jadwal, area;
  bool wajah;
  Employee(
      {required this.kode,
      required this.nama,
      required this.divisi,
      required this.jabatan,
      required this.jadwal,
      required this.area,
      this.wajah = false});
  Map<String, dynamic> toJson() => {
        'kode': kode,
        'nama': nama,
        'divisi': divisi,
        'jabatan': jabatan,
        'jadwal': jadwal,
        'area': area,
        'wajah': wajah
      };
  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
      kode: j['kode'],
      nama: j['nama'],
      divisi: j['divisi'],
      jabatan: j['jabatan'],
      jadwal: j['jadwal'],
      area: j['area'],
      wajah: j['wajah'] ?? false);
}

class WorkSchedule {
  String kode, masuk, pulang;
  int batas;
  WorkSchedule(this.kode, this.masuk, this.pulang, {this.batas = 10});
  Map<String, dynamic> toJson() =>
      {'kode': kode, 'masuk': masuk, 'pulang': pulang, 'batas': batas};
  factory WorkSchedule.fromJson(Map<String, dynamic> j) =>
      WorkSchedule(j['kode'], j['masuk'], j['pulang'], batas: j['batas'] ?? 10);
}

class WorkArea {
  String kode, nama, keterangan;
  double radius, lat, lng;
  WorkArea(
      this.kode, this.nama, this.radius, this.lat, this.lng, this.keterangan);
  Map<String, dynamic> toJson() => {
        'kode': kode,
        'nama': nama,
        'radius': radius,
        'lat': lat,
        'lng': lng,
        'keterangan': keterangan
      };
  factory WorkArea.fromJson(Map<String, dynamic> j) => WorkArea(
      j['kode'],
      j['nama'],
      (j['radius'] as num).toDouble(),
      (j['lat'] as num).toDouble(),
      (j['lng'] as num).toDouble(),
      j['keterangan'] ?? '');
}

class Attendance {
  String id, kode, tanggal;
  String? masuk, pulang, alasanMasuk, alasanPulang;
  String statusMasuk, statusPulang;
  Attendance(
      {required this.id,
      required this.kode,
      required this.tanggal,
      this.masuk,
      this.pulang,
      this.alasanMasuk,
      this.alasanPulang,
      this.statusMasuk = 'Belum',
      this.statusPulang = 'Belum'});
  Map<String, dynamic> toJson() => {
        'id': id,
        'kode': kode,
        'tanggal': tanggal,
        'masuk': masuk,
        'pulang': pulang,
        'alasanMasuk': alasanMasuk,
        'alasanPulang': alasanPulang,
        'statusMasuk': statusMasuk,
        'statusPulang': statusPulang
      };
  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
      id: j['id'],
      kode: j['kode'],
      tanggal: j['tanggal'],
      masuk: j['masuk'],
      pulang: j['pulang'],
      alasanMasuk: j['alasanMasuk'],
      alasanPulang: j['alasanPulang'],
      statusMasuk: j['statusMasuk'] ?? 'Belum',
      statusPulang: j['statusPulang'] ?? 'Belum');
}

class ActivityRecord {
  String id, kode, tanggal, keluar;
  String? kembali;
  ActivityRecord(this.id, this.kode, this.tanggal, this.keluar, [this.kembali]);
  Map<String, dynamic> toJson() => {
        'id': id,
        'kode': kode,
        'tanggal': tanggal,
        'keluar': keluar,
        'kembali': kembali
      };
  factory ActivityRecord.fromJson(Map<String, dynamic> j) => ActivityRecord(
      j['id'], j['kode'], j['tanggal'], j['keluar'], j['kembali']);
}

class Overtime {
  String id, kode, tanggal, otorisasi, bukti, hasil;
  Overtime(this.id, this.kode, this.tanggal, this.otorisasi, this.bukti,
      {this.hasil = 'Belum Diperiksa'});
  Map<String, dynamic> toJson() => {
        'id': id,
        'kode': kode,
        'tanggal': tanggal,
        'otorisasi': otorisasi,
        'bukti': bukti,
        'hasil': hasil
      };
  factory Overtime.fromJson(Map<String, dynamic> j) =>
      Overtime(j['id'], j['kode'], j['tanggal'], j['otorisasi'], j['bukti'],
          hasil: j['hasil'] ?? 'Belum Diperiksa');
}

class AttendanceHome extends StatefulWidget {
  const AttendanceHome({super.key});
  @override
  State<AttendanceHome> createState() => _AttendanceHomeState();
}

class _AttendanceHomeState extends State<AttendanceHome> {
  final blue = const Color(0xFF1765AD);
  final picker = ImagePicker();
  CameraController? cameraController;
  bool cameraReady = false;
  String cameraMessage = 'Tekan Scan Wajah untuk mengaktifkan kamera.';
  FaceDetector? faceDetector;
  bool faceDetected = false;
  bool faceScanning = false;
  String faceScanMessage = 'Tekan Scan Wajah untuk memulai deteksi.';
  String role = 'Pegawai', selectedEmployee = 'PG001', page = 'Dashboard';
  List<Employee> employees = [];
  List<WorkSchedule> schedules = [];
  List<WorkArea> areas = [];
  List<Attendance> attendances = [];
  List<ActivityRecord> activities = [];
  List<Overtime> overtimes = [];
  Position? position;
  bool busy = false;
  String locationMessage = 'Lokasi belum diperiksa.';
  String? lastAttendanceMessage;
  DateTime? historyDate;
  DateTime? reportStart, reportEnd;
  String reportDivision = 'Semua Divisi';
  final divisions = ['IT', 'Keuangan', 'HRD', 'Operasional', 'Pemasaran'];
  @override
  void initState() {
    super.initState();
    _load();
    initializeFaceDetector();
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        setState(() {
          cameraMessage = 'Kamera tidak ditemukan.';
          cameraReady = false;
        });
        return;
      }

      final frontCamera = cameras.where(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );

      final selectedCamera =
          frontCamera.isNotEmpty ? frontCamera.first : cameras.first;

      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        cameraController = controller;
        cameraReady = true;
        cameraMessage = 'Kamera siap digunakan.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cameraReady = false;
        cameraMessage = 'Kamera gagal diaktifkan: $e';
      });
    }
  }


  Future<void> initializeFaceDetector() async {
    try {
      final detector = await FaceDetector.create(
        FaceDetectorOptions(model: VisionModels.faceDetector),
      );
      if (!mounted) {
        await detector.dispose();
        return;
      }
      faceDetector = detector;
      setState(() {
        faceScanMessage = 'Detektor wajah siap. Arahkan wajah ke kamera.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        faceScanMessage = 'Detektor wajah gagal dimuat: $e';
      });
    }
  }

  Future<void> scanFaceNow() async {
    if (cameraController == null ||
        !cameraReady ||
        !cameraController!.value.isInitialized) {
      setState(() {
        faceScanMessage = 'Meminta izin dan mengaktifkan kamera...';
      });
      await initializeCamera();
      if (!mounted) return;
      if (!cameraReady || cameraController == null) return;
      setState(() {
        faceScanMessage = 'Kamera aktif. Posisikan wajah, lalu tekan Scan Wajah sekali lagi.';
      });
      return;
    }
    if (faceDetector == null) {
      toast('Detektor wajah belum siap. Tunggu beberapa saat.');
      return;
    }
    if (faceScanning) return;

    setState(() {
      faceScanning = true;
      faceDetected = false;
      faceScanMessage = 'Sedang memindai wajah...';
    });

    try {
      final photo = await cameraController!.takePicture();
      final bytes = await photo.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw Exception('Gambar dari kamera tidak dapat dibaca.');
      }

      final rgba = decoded.getBytes(order: img.ChannelOrder.rgba);
      final visionImage = VisionImage.fromPixels(
        pixels: rgba,
        width: decoded.width,
        height: decoded.height,
        format: VisionPixelFormat.rgba,
      );

      final result = await faceDetector!.detect(visionImage);
      if (!mounted) return;

      final found = result.detections.isNotEmpty;
      setState(() {
        faceDetected = found;
        faceScanMessage = found
            ? 'Wajah terdeteksi (${result.detections.length}). Identitas pegawai mengikuti pilihan di atas.'
            : 'Wajah belum terdeteksi. Posisikan wajah di depan kamera dan coba lagi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        faceDetected = false;
        faceScanMessage = 'Pemindaian gagal: $e';
      });
    } finally {
      if (mounted) setState(() => faceScanning = false);
    }
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    List<T> read<T>(String key, T Function(Map<String, dynamic>) parser) =>
        ((jsonDecode(p.getString(key) ?? '[]') as List)
            .map((e) => parser(Map<String, dynamic>.from(e)))
            .toList());
    setState(() {
      employees = read('employees', Employee.fromJson);
      schedules = read('schedules', WorkSchedule.fromJson);
      areas = read('areas', WorkArea.fromJson);
      attendances = read('attendances', Attendance.fromJson);
      activities = read('activities', ActivityRecord.fromJson);
      overtimes = read('overtimes', Overtime.fromJson);
      if (employees.isEmpty) {
        employees = [
          Employee(
              kode: 'PG001',
              nama: 'Andi Saputra',
              divisi: 'IT',
              jabatan: 'Programmer',
              jadwal: 'JD001',
              area: 'AR001'),
          Employee(
              kode: 'PG002',
              nama: 'Budi Santoso',
              divisi: 'Keuangan',
              jabatan: 'Staff Keuangan',
              jadwal: 'JD001',
              area: 'AR001'),
          Employee(
              kode: 'PG003',
              nama: 'Citra Lestari',
              divisi: 'HRD',
              jabatan: 'Staff HRD',
              jadwal: 'JD001',
              area: 'AR001')
        ];
      }
      // Pulihkan data demo PG004 jika belum ada, tanpa mengubah data pegawai lain.
      if (!employees.any((e) => e.kode == 'PG004')) {
        employees.add(Employee(
          kode: 'PG004',
          nama: 'Jiaaaa',
          divisi: 'IT',
          jabatan: 'CEO',
          jadwal: 'JD001',
          area: 'AR002',
          wajah: true,
        ));
      }

      if (schedules.isEmpty) {
        schedules = [WorkSchedule('JD001', '08:00', '17:00')];
      }
      if (areas.isEmpty) {
        areas = [
          WorkArea('AR001', 'Kantor PT ABC', 100, -0.89027, 100.34755,
              'Area kantor demo')
        ];
      }
      if (!employees.any((e) => e.kode == selectedEmployee) &&
          employees.isNotEmpty) {
        selectedEmployee = employees.first.kode;
      }
    });
    await _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'employees', jsonEncode(employees.map((e) => e.toJson()).toList()));
    await p.setString(
        'schedules', jsonEncode(schedules.map((e) => e.toJson()).toList()));
    await p.setString(
        'areas', jsonEncode(areas.map((e) => e.toJson()).toList()));
    await p.setString(
        'attendances', jsonEncode(attendances.map((e) => e.toJson()).toList()));
    await p.setString(
        'activities', jsonEncode(activities.map((e) => e.toJson()).toList()));
    await p.setString(
        'overtimes', jsonEncode(overtimes.map((e) => e.toJson()).toList()));
    if (mounted) setState(() {});
  }

  Employee? get current =>
      employees.where((e) => e.kode == selectedEmployee).firstOrNull;
  Employee? emp(String code) =>
      employees.where((e) => e.kode == code).firstOrNull;
  WorkSchedule? schedule(Employee? e) =>
      schedules.where((s) => s.kode == e?.jadwal).firstOrNull;
  WorkArea? area(Employee? e) =>
      areas.where((a) => a.kode == e?.area).firstOrNull;
  Attendance? attendance(String code) => attendances
      .where((a) => a.kode == code && a.tanggal == dateKey())
      .firstOrNull;
  List<String> get menus {
    if (role == 'Pegawai') {
      return [
        'Dashboard',
        'Absensi Masuk / Pulang',
        'Keluar / Kembali',
        'Riwayat Absensi'
      ];
    }
    if (role == 'Admin / Absensi') {
      return [
        'Dashboard',
        'Data Acuan Pegawai',
        'Data Pegawai',
        'Jadwal & Area Kerja',
        'Absensi Masuk / Pulang',
        'Riwayat Absensi',
        'Laporan Absensi'
      ];
    }
    return [
      'Dashboard',
      'Otorisasi Lembur',
      'Pemeriksaan Lembur',
      'Laporan Absensi',
      'Laporan Lembur',
      'Laporan Absensi Final'
    ];
  }

  IconData iconFor(String s) => switch (s) {
        'Dashboard' => Icons.dashboard_outlined,
        'Data Acuan Pegawai' => Icons.badge_outlined,
        'Absensi Masuk / Pulang' => Icons.face_retouching_natural,
        'Keluar / Kembali' => Icons.directions_walk,
        'Riwayat Absensi' => Icons.history,
        'Data Pegawai' => Icons.groups_outlined,
        'Jadwal & Area Kerja' => Icons.location_on_outlined,
        'Otorisasi Lembur' => Icons.timer_outlined,
        'Pemeriksaan Lembur' => Icons.fact_check_outlined,
        'Laporan Absensi' => Icons.bar_chart,
        'Laporan Lembur' => Icons.receipt_long,
        'Laporan Absensi Final' => Icons.assignment_turned_in_outlined,
        _ => Icons.circle
      };
  void go(String p) {
    setState(() => page = p);
  }

  void toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  Future<String?> textDialog(String title, String label,
      {String initial = ''}) async {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(title),
                content: TextField(
                    controller: c,
                    decoration: InputDecoration(labelText: label),
                    autofocus: true),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, c.text.trim()),
                      child: const Text('Simpan'))
                ]));
  }

  Future<void> addEmployee() async {
    if (role != 'Admin / Absensi') {
      toast('Akses ditolak. Hanya Admin yang dapat mengelola data pegawai.');
      return;
    }
    final kode = TextEditingController();
    final nama = TextEditingController();
    final jabatan = TextEditingController();
    String div = divisions.first,
        jad = schedules.first.kode,
        ar = areas.first.kode;
    bool face = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Input Data Acuan Pegawai'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: kode,
                    decoration:
                        const InputDecoration(labelText: 'Kode Pegawai')),
                TextField(
                    controller: nama,
                    decoration:
                        const InputDecoration(labelText: 'Nama Pegawai')),
                DropdownButtonFormField<String>(
                    initialValue: div,
                    decoration: const InputDecoration(labelText: 'Divisi'),
                    items: divisions
                        .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                        .toList(),
                    onChanged: (v) => setD(() => div = v!)),
                TextField(
                    controller: jabatan,
                    decoration: const InputDecoration(labelText: 'Jabatan')),
                DropdownButtonFormField<String>(
                    initialValue: jad,
                    decoration:
                        const InputDecoration(labelText: 'Jadwal Kerja'),
                    items: schedules
                        .map((x) => DropdownMenuItem(
                            value: x.kode,
                            child: Text('${x.kode} (${x.masuk}-${x.pulang})')))
                        .toList(),
                    onChanged: (v) => setD(() => jad = v!)),
                DropdownButtonFormField<String>(
                    initialValue: ar,
                    decoration: const InputDecoration(labelText: 'Area Kerja'),
                    items: areas
                        .map((x) => DropdownMenuItem(
                            value: x.kode, child: Text(x.nama)))
                        .toList(),
                    onChanged: (v) => setD(() => ar = v!)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final f = await picker.pickImage(
                        source: ImageSource.camera, imageQuality: 65);
                    if (f != null) setD(() => face = true);
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                      face ? 'Foto wajah dipilih' : 'Daftarkan foto wajah'),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (kode.text.isEmpty ||
        nama.text.isEmpty ||
        jabatan.text.isEmpty ||
        employees.any((e) => e.kode == kode.text)) {
      toast('Lengkapi data dan pastikan kode pegawai belum digunakan.');
      return;
    }
    employees.add(Employee(
        kode: kode.text,
        nama: nama.text,
        divisi: div,
        jabatan: jabatan.text,
        jadwal: jad,
        area: ar,
        wajah: face));
    selectedEmployee = kode.text;
    await _save();
  }


  Future<void> editEmployee(Employee e) async {
    if (role != 'Admin / Absensi') {
      toast('Akses ditolak. Hanya Admin yang dapat mengedit data pegawai.');
      return;
    }

    final nama = TextEditingController(text: e.nama);
    final jabatan = TextEditingController(text: e.jabatan);
    String div = divisions.contains(e.divisi) ? e.divisi : divisions.first;
    String jad = schedules.any((x) => x.kode == e.jadwal)
        ? e.jadwal
        : schedules.first.kode;
    String ar = areas.any((x) => x.kode == e.area) ? e.area : areas.first.kode;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Edit Pegawai ${e.kode}'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: e.kode,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Kode Pegawai',
                      helperText: 'Kode pegawai tidak dapat diubah.',
                    ),
                  ),
                  TextField(
                    controller: nama,
                    decoration: const InputDecoration(labelText: 'Nama Pegawai'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: div,
                    decoration: const InputDecoration(labelText: 'Divisi'),
                    items: divisions
                        .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setD(() => div = v);
                    },
                  ),
                  TextField(
                    controller: jabatan,
                    decoration: const InputDecoration(labelText: 'Jabatan'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: jad,
                    decoration: const InputDecoration(labelText: 'Jadwal Kerja'),
                    items: schedules
                        .map((x) => DropdownMenuItem(
                              value: x.kode,
                              child: Text('${x.kode} (${x.masuk}-${x.pulang})'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setD(() => jad = v);
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: ar,
                    decoration: const InputDecoration(labelText: 'Area Kerja'),
                    items: areas
                        .map((x) => DropdownMenuItem(
                              value: x.kode,
                              child: Text('${x.kode} - ${x.nama}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setD(() => ar = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Status foto wajah: ${e.wajah ? 'Foto pernah dipilih' : 'Belum ada foto'}. '
                      'Pengeditan ini tidak melakukan verifikasi biometrik.',
                      style: const TextStyle(fontSize: 12, color: Colors.deepOrange),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      if (nama.text.trim().isEmpty || jabatan.text.trim().isEmpty) {
        toast('Nama dan jabatan wajib diisi.');
      } else {
        e.nama = nama.text.trim();
        e.divisi = div;
        e.jabatan = jabatan.text.trim();
        e.jadwal = jad;
        e.area = ar;
        await _save();
        toast('Data ${e.nama} berhasil diperbarui.');
      }
    }
    nama.dispose();
    jabatan.dispose();
  }

  Future<void> deleteEmployee(Employee e) async {
    if (role != 'Admin / Absensi') {
      toast('Akses ditolak. Hanya Admin yang dapat menghapus data pegawai.');
      return;
    }
    if (employees.any((x) => x.kode == e.kode)) {
      employees.remove(e);
      if (selectedEmployee == e.kode && employees.isNotEmpty) {
        selectedEmployee = employees.first.kode;
      }
      await _save();
    }
  }

  Future<void> checkLocation() async {
    setState(() => busy = true);
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Layanan lokasi perangkat belum aktif.');
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi tidak diberikan.');
      }
      position = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.high));
      locationMessage =
          'Lokasi diperoleh: ${position!.latitude.toStringAsFixed(5)}, ${position!.longitude.toStringAsFixed(5)}';
    } catch (e) {
      position = null;
      locationMessage = 'Gagal mendapatkan lokasi: $e';
    }
    setState(() => busy = false);
  }

  double distance(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000;
    double rad(double x) => x * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  Future<void> processAttendance(String type) async {
    final e = current;
    if (e == null) {
      toast('Pilih pegawai terlebih dahulu.');
      return;
    }
    final record = attendance(e.kode);
    final now = DateTime.now();
    final time = timeKey(now);
    final workArea = area(e);
    final sch = schedule(e);

    String reason = '';

    void addReason(String message) {
      reason = reason.isEmpty ? message : '$reason $message';
    }

    if (!e.wajah) {
      addReason('Data wajah pegawai belum terdaftar.');
    }

    if (!faceDetected) {
      addReason('Wajah belum berhasil dideteksi. Lakukan Scan Wajah terlebih dahulu.');
    }

    if (workArea == null) {
      addReason('Area kerja belum tersedia.');
    } else if (position == null) {
      addReason('Lokasi belum diperiksa.');
    } else {
      final d = distance(
        position!.latitude,
        position!.longitude,
        workArea.lat,
        workArea.lng,
      );

      if (d > workArea.radius) {
        addReason('Pegawai berada di luar area kerja (${d.round()} meter).');
      }
    }

    if (type == 'masuk') {
      if (record?.masuk != null) {
        toast('Absensi masuk hari ini sudah tercatat.');
        return;
      }
      if (sch == null) {
        toast('Jadwal pegawai belum tersedia.');
        return;
      }
      final parts = sch.masuk.split(':').map(int.parse).toList();
      final late = (now.hour * 60 + now.minute) - (parts[0] * 60 + parts[1]);
      if (late >= sch.batas) {
        addReason(
          'Keterlambatan mencapai ${sch.batas} menit atau lebih.',
        );
      }
      final accepted = reason.isEmpty;
      final a = record ??
          Attendance(id: makeId('ABS'), kode: e.kode, tanggal: dateKey());
      if (!attendances.contains(a)) attendances.add(a);
      a.statusMasuk = accepted ? 'Diterima' : 'Ditolak';
      a.alasanMasuk = accepted ? null : reason;
      if (accepted) a.masuk = time;
      lastAttendanceMessage = accepted
          ? 'Absensi Masuk Diterima • ${e.nama} • $time'
          : 'Absensi Masuk Ditolak • $reason';
    } else {
      if (record == null || record.statusMasuk != 'Diterima') {
        toast('Absensi masuk yang diterima belum ditemukan.');
        return;
      }
      if (record.pulang != null) {
        toast('Absensi pulang hari ini sudah tercatat.');
        return;
      }
      final accepted = reason.isEmpty;
      record.statusPulang = accepted ? 'Diterima' : 'Ditolak';
      record.alasanPulang = accepted ? null : reason;
      if (accepted) record.pulang = time;
      lastAttendanceMessage = accepted
          ? 'Absensi Pulang Diterima • ${e.nama} • $time'
          : 'Absensi Pulang Ditolak • $reason';
    }
    await _save();
  }

  Future<void> recordActivity(String type) async {
    final e = current;
    if (e == null) return;
    final a = attendance(e.kode);
    if (a == null || a.statusMasuk != 'Diterima') {
      toast('Pegawai harus memiliki absensi masuk yang diterima.');
      return;
    }
    final open = activities
        .where((x) =>
            x.kode == e.kode && x.tanggal == dateKey() && x.kembali == null)
        .firstOrNull;
    if (type == 'keluar') {
      if (open != null) {
        toast('Aktivitas keluar sebelumnya belum ditutup.');
        return;
      }
      activities
          .add(ActivityRecord(makeId('AKT'), e.kode, dateKey(), timeKey()));
    } else {
      if (open == null) {
        toast('Belum ada catatan waktu keluar.');
        return;
      }
      open.kembali = timeKey();
    }
    await _save();
    toast('Waktu $type berhasil dicatat: ${timeKey()}');
  }

  Future<void> addSchedule() async {
    final k = TextEditingController(),
        m = TextEditingController(text: '08:00'),
        p = TextEditingController(text: '17:00');
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Tambah Jadwal Kerja'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: k,
                      decoration:
                          const InputDecoration(labelText: 'Kode Jadwal')),
                  TextField(
                      controller: m,
                      decoration: const InputDecoration(
                          labelText: 'Jam Masuk (HH:mm)')),
                  TextField(
                      controller: p,
                      decoration: const InputDecoration(
                          labelText: 'Jam Pulang (HH:mm)'))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Batal')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Simpan'))
                ]));
    if (ok == true) {
      if (k.text.isEmpty || schedules.any((x) => x.kode == k.text)) {
        toast('Kode jadwal kosong atau sudah digunakan.');
        return;
      }
      schedules.add(WorkSchedule(k.text, m.text, p.text));
      await _save();
    }
  }

  Future<void> editArea(WorkArea areaItem) async {
    if (role != 'Admin / Absensi') {
      toast('Hanya Admin yang dapat mengubah area kerja.');
      return;
    }

    final nama = TextEditingController(text: areaItem.nama);
    final radius = TextEditingController(text: areaItem.radius.toString());
    final latitude = TextEditingController(text: areaItem.lat.toString());
    final longitude = TextEditingController(text: areaItem.lng.toString());
    final keterangan = TextEditingController(text: areaItem.keterangan);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Area ${areaItem.kode}'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                initialValue: areaItem.kode,
                readOnly: true,
                decoration: const InputDecoration(labelText: 'Kode Area'),
              ),
              TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama Area'),
              ),
              TextField(
                controller: radius,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Radius (meter)'),
              ),
              TextField(
                controller: latitude,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(labelText: 'Latitude'),
              ),
              TextField(
                controller: longitude,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(labelText: 'Longitude'),
              ),
              TextField(
                controller: keterangan,
                decoration: const InputDecoration(labelText: 'Keterangan'),
                maxLines: 2,
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan Perubahan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      try {
        final newRadius = double.parse(radius.text.trim().replaceAll(',', '.'));
        final newLat = double.parse(latitude.text.trim().replaceAll(',', '.'));
        final newLng = double.parse(longitude.text.trim().replaceAll(',', '.'));
        if (nama.text.trim().isEmpty || newRadius <= 0 ||
            newLat < -90 || newLat > 90 || newLng < -180 || newLng > 180) {
          throw const FormatException();
        }
        areaItem.nama = nama.text.trim();
        areaItem.radius = newRadius;
        areaItem.lat = newLat;
        areaItem.lng = newLng;
        areaItem.keterangan = keterangan.text.trim();
        await _save();
        toast('Area ${areaItem.kode} berhasil diperbarui.');
      } catch (_) {
        toast('Data tidak valid. Periksa radius dan koordinat latitude/longitude.');
      }
    }

    nama.dispose();
    radius.dispose();
    latitude.dispose();
    longitude.dispose();
    keterangan.dispose();
  }

  Future<void> addArea() async {
    final k = TextEditingController(),
        n = TextEditingController(),
        r = TextEditingController(text: '100'),
        lat = TextEditingController(),
        lng = TextEditingController(),
        ket = TextEditingController();
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Tambah Area Kerja'),
                content: SizedBox(
                    width: 440,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: k,
                          decoration:
                              const InputDecoration(labelText: 'Kode Area')),
                      TextField(
                          controller: n,
                          decoration:
                              const InputDecoration(labelText: 'Nama Area')),
                      TextField(
                          controller: r,
                          decoration: const InputDecoration(
                              labelText: 'Radius (meter)'),
                          keyboardType: TextInputType.number),
                      TextField(
                          controller: lat,
                          decoration:
                              const InputDecoration(labelText: 'Latitude'),
                          keyboardType: TextInputType.number),
                      TextField(
                          controller: lng,
                          decoration:
                              const InputDecoration(labelText: 'Longitude'),
                          keyboardType: TextInputType.number),
                      TextField(
                          controller: ket,
                          decoration: const InputDecoration(
                              labelText: 'Keterangan Lokasi'))
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Batal')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Simpan'))
                ]));
    if (ok == true) {
      try {
        if ([k.text, n.text, r.text, lat.text, lng.text]
                .any((x) => x.isEmpty) ||
            areas.any((x) => x.kode == k.text)) {
          throw Exception();
        }
        areas.add(WorkArea(k.text, n.text, double.parse(r.text),
            double.parse(lat.text), double.parse(lng.text), ket.text));
        await _save();
      } catch (_) {
        toast('Periksa kembali data area dan kode area.');
      }
    }
  }

  Future<void> addOvertime() async {
    if (employees.isEmpty) return;
    String code = employees.first.kode;
    final date = TextEditingController(text: dateKey()),
        auth = TextEditingController();
    String proof = '';
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => StatefulBuilder(
            builder: (c, setD) => AlertDialog(
                    title: const Text('Input Otorisasi Lembur'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      DropdownButtonFormField(
                        initialValue: code,
                        decoration: const InputDecoration(labelText: 'Pegawai'),
                        items: employees
                            .map((e) => DropdownMenuItem(
                                value: e.kode,
                                child: Text('${e.kode} - ${e.nama}')))
                            .toList(),
                        onChanged: (v) => setD(() => code = v!),
                      ),
                      TextField(
                          controller: date,
                          decoration: const InputDecoration(
                              labelText: 'Tanggal Penugasan (YYYY-MM-DD)')),
                      TextField(
                          controller: auth,
                          decoration: const InputDecoration(
                              labelText: 'Data Otorisasi Lembur'),
                          maxLines: 3),
                      OutlinedButton.icon(
                          onPressed: () async {
                            final f = await picker.pickImage(
                                source: ImageSource.gallery);
                            if (f != null) setD(() => proof = f.name);
                          },
                          icon: const Icon(Icons.attach_file),
                          label: Text(proof.isEmpty
                              ? 'Pilih bukti pelaksanaan'
                              : proof))
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Batal')),
                      FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Simpan'))
                    ])));
    if (ok == true) {
      if (auth.text.isEmpty || proof.isEmpty) {
        toast('Otorisasi dan bukti pelaksanaan wajib diisi.');
        return;
      }
      overtimes.add(Overtime(makeId('OT'), code, date.text, auth.text, proof));
      await _save();
    }
  }

  Future<void> inspectOvertime(Overtime o, String result) async {
    o.hasil = result;
    await _save();
  }

  List<Attendance> get filtered {
    return attendances.where((a) {
      final e = emp(a.kode);
      if (e == null) return false;
      if (reportStart != null &&
          a.tanggal.compareTo(dateKey(reportStart)) < 0) {
        return false;
      }
      if (reportEnd != null && a.tanggal.compareTo(dateKey(reportEnd)) > 0) {
        return false;
      }
      if (reportDivision != 'Semua Divisi' && e.divisi != reportDivision) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
        body: SafeArea(
            child: Row(children: [
          if (wide)
            NavigationRail(
                backgroundColor: const Color(0xFF172B4D),
                extended: true,
                selectedIndex: menus.indexOf(page).clamp(0, menus.length - 1),
                onDestinationSelected: (i) => go(menus[i]),
                leading: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PT ABC',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold)),
                          Text('Sistem Informasi Absensi',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 11))
                        ])),
                destinations: menus
                    .map((m) => NavigationRailDestination(
                        icon: Icon(iconFor(m), color: Colors.white70),
                        selectedIcon: Icon(iconFor(m), color: Colors.white),
                        label: Text(m,
                            style: const TextStyle(color: Colors.white))))
                    .toList()),
          Expanded(
              child: Column(children: [
            _topbar(wide),
            Expanded(child: menus.contains(page) ? _content() : _content())
          ]))
        ])),
        drawer: wide
            ? null
            : Drawer(
                child: ListView(children: [
                const DrawerHeader(
                    child: Text('PT ABC\nSistem Informasi Absensi',
                        style: TextStyle(fontSize: 22))),
                ...menus.map((m) => ListTile(
                    leading: Icon(iconFor(m)),
                    title: Text(m),
                    selected: page == m,
                    onTap: () {
                      Navigator.pop(context);
                      go(m);
                    }))
              ])),
        appBar: wide
            ? null
            : AppBar(title: Text(page), backgroundColor: Colors.white));
  }

  Widget _topbar(bool wide) => Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Row(children: [
        if (wide)
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(page,
                    style: const TextStyle(
                        fontSize: 23, fontWeight: FontWeight.bold)),
                const Text('Sistem Manajemen Absensi Pegawai PT ABC',
                    style: TextStyle(color: Colors.grey))
              ]))
        else
          const Spacer(),
        DropdownButton<String>(
            value: role,
            items: ['Pegawai', 'Admin / Absensi', 'Bagian Penggajian']
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() {
                  role = v!;
                  page = 'Dashboard';
                })),

      ]));
  Widget _content() {
    if (!menus.contains(page)) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Akses ditolak. Menu ini tidak tersedia untuk role Anda.'),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: switch (page) {
            'Dashboard' => _dashboard(),
            'Data Acuan Pegawai' => _profilePage(),
            'Absensi Masuk / Pulang' => _attendancePage(),
            'Keluar / Kembali' => _activityPage(),
            'Riwayat Absensi' => _historyPage(),
            'Data Pegawai' => _employeePage(),
            'Jadwal & Area Kerja' => _scheduleAreaPage(),
            'Otorisasi Lembur' => _overtimePage(),
            'Pemeriksaan Lembur' => _inspectionPage(),
            'Laporan Absensi' => _reportPage(),
            'Laporan Lembur' => _overtimeReportPage(),
            'Laporan Absensi Final' => _finalPage(),
            _ => [const Text('Menu tidak tersedia')]
          }));
  }

  Widget panel(Widget child) => Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(padding: const EdgeInsets.all(18), child: child));
  Widget stat(String label, String value, IconData icon) => Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(
                backgroundColor: blue.withValues(alpha: .1),
                child: Icon(icon, color: blue)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label,
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF245B91)))
                ]))
          ])));
  List<Widget> _dashboard() => [
        Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1765AD), Color(0xFF359BE4)]),
                borderRadius: BorderRadius.circular(14)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Selamat Datang di Sistem Absensi PT ABC',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              const Text(
                  'Pengelolaan kehadiran pegawai secara terkomputerisasi.',
                  style: TextStyle(color: Colors.white)),
              Text(displayDate(), style: const TextStyle(color: Colors.white70))
            ])),
        const SizedBox(height: 14),
        Wrap(spacing: 12, runSpacing: 12, children: [
          stat('Total Pegawai', '${employees.length}', Icons.groups),
          stat(
              'Absensi Diterima',
              '${attendances.where((a) => a.statusMasuk == 'Diterima').length}',
              Icons.check_circle),
          stat(
              'Absensi Ditolak',
              '${attendances.where((a) => a.statusMasuk == 'Ditolak').length}',
              Icons.cancel),
          stat(
              'Menunggu Pemeriksaan',
              '${overtimes.where((o) => o.hasil == 'Belum Diperiksa').length}',
              Icons.pending_actions)
        ]),
        const SizedBox(height: 14),
        panel(const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Informasi Sistem',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              SizedBox(height: 8),
              Text(
                  'Sistem mencatat absensi masuk dan pulang, memeriksa data wajah dan lokasi pegawai, mencatat aktivitas keluar dan kembali, serta mengelola otorisasi lembur dan laporan absensi PT ABC.')
            ])),
        const SizedBox(height: 14),
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Aktivitas Absensi Terbaru',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          _table(
              ['Kode', 'Nama', 'Tanggal', 'Masuk', 'Pulang', 'Status'],
              attendances.reversed
                  .take(10)
                  .map((a) => [
                        a.kode,
                        emp(a.kode)?.nama ?? '-',
                        a.tanggal,
                        a.masuk ?? '-',
                        a.pulang ?? '-',
                        a.statusMasuk
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _profilePage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Input Data Acuan Pegawai',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Text('Data identitas, wajah, jadwal, dan area kerja pegawai.'),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: employees.isEmpty || schedules.isEmpty || areas.isEmpty
                  ? null
                  : addEmployee,
              icon: const Icon(Icons.person_add),
              label: const Text('Tambah Data Pegawai')),
          const SizedBox(height: 10),
          const Text(
              'Data acuan digunakan sebagai dasar pemeriksaan absensi. Foto wajah yang didaftarkan pada prototipe ini belum menjadi model pengenalan biometrik.')
        ]))
      ];
  List<Widget> _attendancePage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Text('Input Absensi Masuk dan Pulang',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          StreamBuilder<DateTime>(
              stream: Stream.periodic(
                  const Duration(seconds: 1), (_) => DateTime.now()),
              builder: (c, s) => Text(
                  DateFormat('HH:mm:ss').format(s.data ?? DateTime.now()),
                  style: TextStyle(
                      fontSize: 40, fontWeight: FontWeight.bold, color: blue))),
          Text(displayDate(), style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
              width: 320,
              height: 240,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: const Color(0xFF182B43),
                  borderRadius: BorderRadius.circular(12)),
              child: cameraReady && cameraController != null
                  ? CameraPreview(cameraController!)
                  : Center(
                      child: Text(
                        cameraMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    )),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: faceScanning ? null : scanFaceNow,
            icon: faceScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.face_retouching_natural),
            label: Text(faceScanning ? 'Memindai...' : 'Scan Wajah'),
          ),
          Text(
            faceScanMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: faceDetected ? Colors.green : Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          // Pilih akun pegawai yang sedang melakukan absensi.
          // FaceDetector hanya mendeteksi wajah, bukan mengenali identitas orang.
          SizedBox(
            width: 320,
            child: DropdownButtonFormField<String>(
              initialValue: employees.any((e) => e.kode == selectedEmployee)
                  ? selectedEmployee
                  : null,
              decoration: const InputDecoration(
                labelText: 'Pilih Pegawai',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: employees
                  .map((e) => DropdownMenuItem<String>(
                        value: e.kode,
                        child: Text('${e.kode} - ${e.nama}'),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  selectedEmployee = value;
                  faceDetected = false;
                  faceScanMessage =
                      'Pegawai dipilih. Tekan Scan Wajah untuk mendeteksi wajah.';
                  lastAttendanceMessage = null;
                });
              },
            ),
          ),
          const SizedBox(height: 8),
          Text('Pegawai terpilih: ${current?.nama ?? '-'} (${current?.kode ?? '-'})'),
          Text(
              'Status foto: ${current?.wajah == true ? 'Foto pernah didaftarkan' : 'Belum ada foto'}'),
          const Text(
            'Catatan: pemindaian saat ini mendeteksi keberadaan wajah, belum mencocokkan identitas biometrik.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.deepOrange),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
                onPressed: busy ? null : checkLocation,
                icon: const Icon(Icons.my_location),
                label: const Text('Periksa Lokasi Saya')),
            FilledButton.icon(
                onPressed: () => processAttendance('masuk'),
                icon: const Icon(Icons.login),
                label: const Text('Proses Absensi Masuk')),
            FilledButton.icon(
                onPressed: () => processAttendance('pulang'),
                icon: const Icon(Icons.logout),
                label: const Text('Proses Absensi Pulang'))
          ]),
          if (busy) const CircularProgressIndicator(),
          Text(locationMessage),
          if (lastAttendanceMessage != null)
            Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: lastAttendanceMessage!.contains('Ditolak')
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(lastAttendanceMessage!))
        ])),
        const SizedBox(height: 12),
        panel(const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ketentuan Absensi',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(
                  '• Identitas wajah harus terdaftar.\n• Pegawai harus berada dalam area kerja yang ditentukan.\n• Keterlambatan masuk harus kurang dari 10 menit.\n• Absensi masuk dan pulang dicatat secara terpisah.\n• Jika persyaratan tidak terpenuhi, absensi ditolak dengan alasan.')
            ])),
      ];
  List<Widget> _activityPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pencatatan Aktivitas Keluar dan Kembali',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text('Catat aktivitas pegawai selama jam kerja.'),
          Wrap(spacing: 10, children: [
            FilledButton.icon(
                onPressed: () => recordActivity('keluar'),
                icon: const Icon(Icons.exit_to_app),
                label: const Text('Catat Waktu Keluar')),
            FilledButton.icon(
                onPressed: () => recordActivity('kembali'),
                icon: const Icon(Icons.assignment_return),
                label: const Text('Catat Waktu Kembali'))
          ])
        ])),
        const SizedBox(height: 12),
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Riwayat Keluar dan Kembali',
              style: TextStyle(fontWeight: FontWeight.bold)),
          _table(
              ['Nama', 'Tanggal', 'Waktu Keluar', 'Waktu Kembali'],
              activities
                  .map((a) => [
                        emp(a.kode)?.nama ?? a.kode,
                        a.tanggal,
                        a.keluar,
                        a.kembali ?? 'Belum kembali'
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _historyPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Riwayat Absensi Pegawai',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                    initialDate: historyDate ?? DateTime.now());
                setState(() => historyDate = d);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(historyDate == null
                  ? 'Semua tanggal'
                  : dateKey(historyDate))),
          _table(
              [
                'Tanggal',
                'Jam Masuk',
                'Jam Pulang',
                'Status Masuk',
                'Status Pulang',
                'Alasan Penolakan'
              ],
              attendances
                  .where((a) =>
                      (role != 'Pegawai' || a.kode == selectedEmployee) &&
                      (historyDate == null ||
                          a.tanggal == dateKey(historyDate)))
                  .map((a) => [
                        a.tanggal,
                        a.masuk ?? '-',
                        a.pulang ?? '-',
                        a.statusMasuk,
                        a.statusPulang,
                        [a.alasanMasuk, a.alasanPulang]
                            .where((x) => x != null && x.isNotEmpty)
                            .join(' | ')
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _employeePage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Data Pegawai PT ABC',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            FilledButton.icon(
                onPressed: addEmployee,
                icon: const Icon(Icons.add),
                label: const Text('Tambah'))
          ]),
          _table(
              [
                'Kode',
                'Nama',
                'Divisi',
                'Jabatan',
                'Jadwal',
                'Area',
                'Data Wajah'
              ],
              employees
                  .map((e) => [
                        e.kode,
                        e.nama,
                        e.divisi,
                        e.jabatan,
                        e.jadwal,
                        e.area,
                        e.wajah ? 'Foto pernah dipilih' : 'Belum ada'
                      ])
                  .toList(),
              actions: employees
                  .map((e) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: () => editEmployee(e),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('EDIT'),
                          ),
                          IconButton(
                            tooltip: 'Hapus pegawai',
                            onPressed: () => deleteEmployee(e),
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ))
                  .toList())
        ]))
      ];
  List<Widget> _scheduleAreaPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Pengaturan Jadwal Kerja',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            FilledButton.icon(
                onPressed: addSchedule,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jadwal'))
          ]),
          _table(
              ['Kode', 'Jam Masuk', 'Jam Pulang', 'Batas Terlambat'],
              schedules
                  .map((s) => [s.kode, s.masuk, s.pulang, '${s.batas} menit'])
                  .toList(),
              actions: schedules
                  .map((s) => IconButton(
                      onPressed: () async {
                        if (employees.any((e) => e.jadwal == s.kode)) {
                          toast('Jadwal masih digunakan pegawai.');
                          return;
                        }
                        schedules.remove(s);
                        await _save();
                      },
                      icon: const Icon(Icons.delete_outline)))
                  .toList())
        ])),
        const SizedBox(height: 12),
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Pengaturan Area Kerja',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            FilledButton.icon(
                onPressed: addArea,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Area'))
          ]),
          _table(
              ['Kode', 'Nama Area', 'Radius', 'Koordinat', 'Keterangan'],
              areas
                  .map((a) => [
                        a.kode,
                        a.nama,
                        '${a.radius} m',
                        '${a.lat}, ${a.lng}',
                        a.keterangan
                      ])
                  .toList(),
              actions: areas
                  .map((a) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: () => editArea(a),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('EDIT'),
                          ),
                          IconButton(
                            tooltip: 'Hapus area',
                            onPressed: () async {
                              if (employees.any((e) => e.area == a.kode)) {
                                toast('Area masih digunakan pegawai. Ubah area pegawai terlebih dahulu.');
                                return;
                              }
                              areas.remove(a);
                              await _save();
                            },
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                          ),
                        ],
                      ))
                  .toList())
        ]))
      ];
  List<Widget> _overtimePage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Input Otorisasi Lembur',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            FilledButton.icon(
                onPressed: addOvertime,
                icon: const Icon(Icons.add),
                label: const Text('Input Otorisasi'))
          ]),
          _table(
              ['Pegawai', 'Tanggal', 'Otorisasi', 'Bukti', 'Hasil Pemeriksaan'],
              overtimes
                  .map((o) => [
                        emp(o.kode)?.nama ?? o.kode,
                        o.tanggal,
                        o.otorisasi,
                        o.bukti,
                        o.hasil
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _inspectionPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pemeriksaan Otorisasi dan Bukti Lembur',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ...overtimes.map((o) => ListTile(
              title: Text('${emp(o.kode)?.nama ?? o.kode} • ${o.tanggal}'),
              subtitle:
                  Text('${o.otorisasi}\nBukti: ${o.bukti}\nHasil: ${o.hasil}'),
              isThreeLine: true,
              trailing: o.hasil == 'Belum Diperiksa'
                  ? PopupMenuButton<String>(
                      onSelected: (v) => inspectOvertime(o, v),
                      itemBuilder: (c) => const [
                            PopupMenuItem(
                                value: 'Sesuai', child: Text('Sesuai')),
                            PopupMenuItem(
                                value: 'Tidak Sesuai',
                                child: Text('Tidak Sesuai'))
                          ])
                  : null))
        ]))
      ];
  List<Widget> _reportPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Laporan Absensi dan Hari Kerja',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      initialDate: reportStart ?? DateTime.now());
                  setState(() => reportStart = d);
                },
                child: Text(
                    'Dari: ${reportStart == null ? '-' : dateKey(reportStart)}')),
            OutlinedButton(
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      initialDate: reportEnd ?? DateTime.now());
                  setState(() => reportEnd = d);
                },
                child: Text(
                    'Sampai: ${reportEnd == null ? '-' : dateKey(reportEnd)}')),
            DropdownButton<String>(
                value: reportDivision,
                items: ['Semua Divisi', ...divisions]
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) => setState(() => reportDivision = v!))
          ]),
          Wrap(spacing: 12, children: [
            stat('Total Catatan', '${filtered.length}', Icons.list_alt),
            stat(
                'Absensi Diterima',
                '${filtered.where((a) => a.statusMasuk == 'Diterima').length}',
                Icons.check),
            stat(
                'Hari Kerja',
                '${filtered.where((a) => a.statusMasuk == 'Diterima').map((a) => '${a.kode}-${a.tanggal}').toSet().length}',
                Icons.calendar_today)
          ]),
          _table(
              [
                'Kode',
                'Nama',
                'Divisi',
                'Tanggal',
                'Masuk',
                'Pulang',
                'Status Masuk',
                'Penolakan'
              ],
              filtered
                  .map((a) => [
                        a.kode,
                        emp(a.kode)?.nama ?? '-',
                        emp(a.kode)?.divisi ?? '-',
                        a.tanggal,
                        a.masuk ?? '-',
                        a.pulang ?? '-',
                        a.statusMasuk,
                        a.alasanMasuk ?? '-'
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _overtimeReportPage() => [
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Laporan Lembur Pegawai',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          _table(
              ['Pegawai', 'Tanggal', 'Otorisasi', 'Bukti', 'Hasil Pemeriksaan'],
              overtimes
                  .map((o) => [
                        emp(o.kode)?.nama ?? o.kode,
                        o.tanggal,
                        o.otorisasi,
                        o.bukti,
                        o.hasil
                      ])
                  .toList())
        ]))
      ];
  List<Widget> _finalPage() {
    final accepted =
        attendances.where((a) => a.statusMasuk == 'Diterima').toList();
    return [
      panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Laporan Absensi Final PT ABC',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Wrap(spacing: 12, runSpacing: 12, children: [
          stat('Total Pegawai', '${employees.length}', Icons.groups),
          stat(
              'Total Hari Kerja Tercatat',
              '${accepted.map((a) => '${a.kode}-${a.tanggal}').toSet().length}',
              Icons.calendar_month),
          stat('Absensi Diterima', '${accepted.length}', Icons.check_circle),
          stat(
              'Lembur Sesuai',
              '${overtimes.where((o) => o.hasil == 'Sesuai').length}',
              Icons.timer)
        ]),
        const Divider(),
        Text('Tanggal cetak: ${dateKey()}'),
        const Text(
            'Laporan ini merupakan prototipe laporan akhir untuk pemeriksaan bagian penggajian.')
      ]))
    ];
  }

  @override
  void dispose() {
    cameraController?.dispose();
    faceDetector?.dispose();
    super.dispose();
  }

  Widget _table(
    List<String> headers,
    List<List<String>> rows, {
    List<Widget>? actions,
  }) {
    if (rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: Text('Belum ada data'),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          ...headers.map(
            (h) => DataColumn(
              label: Text(
                h,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (actions != null)
            const DataColumn(
              label: Text('Aksi'),
            ),
        ],
        rows: List.generate(
          rows.length,
          (i) => DataRow(
            cells: [
              ...rows[i].map(
                (v) => DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 220,
                    ),
                    child: Text(
                      v,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              if (actions != null) DataCell(actions[i]),
            ],
          ),
        ),
      ),
    );
  }
}
