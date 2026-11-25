import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';

class TeacherProfilePage extends StatelessWidget {
  const TeacherProfilePage({
    super.key,
    required this.store,
    required this.openSettings,
    required this.openLibrary,
    required this.openRecords,
    this.displayName = 'Teacher',
    this.email,
    this.onSignOut,
    this.onAccount,
    this.onTutorial,
  });
  final TeachingStore store;
  final String displayName;
  final String? email;
  final VoidCallback openSettings, openLibrary, openRecords;
  final VoidCallback? onSignOut;
  final VoidCallback? onAccount, onTutorial;
  TeacherProfile get profile =>
      store.teacherProfile ??
      TeacherProfile(
        name: displayName == 'Teacher' ? 'Cikgu Nur Aina' : displayName,
        email: email?.isNotEmpty == true ? email! : 'aina@example.com',
        school: 'SK Seri Murni',
        subject: store.text('Mathematics', 'Matematik'),
        year: store.text('Year 6', 'Tahun 6'),
        experience: store.text('5 years', '5 tahun'),
        qualification: store.text(
          'Bachelor of Education (Mathematics)',
          'Ijazah Sarjana Muda Pendidikan (Matematik)',
        ),
        bio: store.text(
          'Helping pupils build confidence in mathematics, one small step at a time.',
          'Membantu murid membina keyakinan dalam matematik, selangkah demi selangkah.',
        ),
        demo: true,
      );
  @override
  Widget build(BuildContext context) {
    final p = profile;
    String t(String en, String ms) => store.text(en, ms);
    final initials = p.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0])
        .join()
        .toUpperCase();
    Widget detail(IconData icon, String label, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.brand),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      subtitle: Text(
        value.isEmpty ? t('Not added', 'Belum ditambah') : value,
        style: const TextStyle(
          color: AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return TeachingPageBody(
      title: t('Profile', 'Profil'),
      subtitle: '',
      children: [
        if (onAccount != null) ...[
          FilledButton.icon(
            key: const Key('profile-account'),
            onPressed: onAccount,
            icon: const Icon(Icons.login),
            label: Text(t('Sign up / Sign in', 'Daftar / Log masuk')),
          ),
          const SizedBox(height: 16),
        ],
        if (onTutorial != null) ...[
          FilledButton.tonalIcon(
            key: const Key('profile-tutorial'),
            onPressed: onTutorial,
            icon: const Icon(Icons.help_outline),
            label: Text(
              t('How to use TeachVision', 'Cara menggunakan TeachVision'),
            ),
          ),
          const SizedBox(height: 16),
        ],
        TeachingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.brand,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 23,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${p.subject} · ${p.year}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (p.demo) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TeachingTag(
                    t(
                      'Demo profile · edit your details',
                      'Profil contoh · sunting butiran anda',
                    ),
                    color: AppColors.amber,
                  ),
                ),
              ],
              if (p.bio.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(p.bio, style: const TextStyle(height: 1.5)),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('edit-teacher-profile'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EditTeacherProfilePage(store: store, profile: p),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
                label: Text(t('Edit profile', 'Sunting profil')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TeachingCard(
          accent: AppColors.teal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              teachingSection(t('School & teaching', 'Sekolah & pengajaran')),
              detail(Icons.school_outlined, t('School', 'Sekolah'), p.school),
              detail(
                Icons.menu_book_outlined,
                t('Subject', 'Mata pelajaran'),
                p.subject,
              ),
              detail(
                Icons.badge_outlined,
                t('Qualification', 'Kelayakan'),
                p.qualification,
              ),
              detail(
                Icons.workspace_premium_outlined,
                t('Teaching experience', 'Pengalaman mengajar'),
                p.experience,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TeachingCard(
          accent: AppColors.amber,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              teachingSection(t('Contact details', 'Maklumat hubungan')),
              detail(Icons.email_outlined, t('Email', 'E-mel'), p.email),
              detail(Icons.phone_outlined, t('Phone', 'Telefon'), p.phone),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TeachingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              teachingSection(t('My teaching', 'Pengajaran saya')),
              OutlinedButton.icon(
                onPressed: openSettings,
                icon: const Icon(Icons.language),
                label: Text(
                  t(
                    'School and language settings',
                    'Tetapan sekolah dan bahasa',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: openLibrary,
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(
                  t('Teaching pack library', 'Koleksi pek pengajaran'),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: openRecords,
                icon: const Icon(Icons.history),
                label: Text(
                  t(
                    'Teaching records and follow-ups',
                    'Rekod pengajaran dan susulan',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onSignOut != null) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: Text(t('Sign out', 'Log keluar')),
          ),
        ],
      ],
    );
  }
}

class EditTeacherProfilePage extends StatefulWidget {
  const EditTeacherProfilePage({
    super.key,
    required this.store,
    required this.profile,
  });
  final TeachingStore store;
  final TeacherProfile profile;
  @override
  State<EditTeacherProfilePage> createState() => _EditTeacherProfilePageState();
}

class _EditTeacherProfilePageState extends State<EditTeacherProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _fields = {
    for (final e in widget.profile.toJson().entries.where(
      (e) => e.value is String,
    ))
      e.key: TextEditingController(text: e.value as String),
  };
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String t(String en, String ms) => widget.store.text(en, ms);
  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final p = TeacherProfile.fromJson({
      for (final e in _fields.entries) e.key: e.value.text.trim(),
    });
    final ok = await widget.store.putTeacherProfile(p);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = t(
          'Could not save your profile. Please retry.',
          'Profil tidak dapat disimpan. Cuba semula.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('Edit profile', 'Sunting profil'))),
    body: Form(
      key: _form,
      child: TeachingPageBody(
        title: t('Your teacher details', 'Butiran guru anda'),
        subtitle: '',
        children: [
          for (final (id, en, ms) in [
            ('name', 'Full name', 'Nama penuh'),
            ('school', 'School', 'Sekolah'),
            ('subject', 'Subject', 'Mata pelajaran'),
            ('year', 'Year taught', 'Tahun diajar'),
            ('email', 'Email', 'E-mel'),
            ('phone', 'Phone', 'Telefon'),
            ('qualification', 'Qualification', 'Kelayakan'),
            ('experience', 'Teaching experience', 'Pengalaman mengajar'),
            ('bio', 'About me', 'Tentang saya'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                key: ValueKey('teacher-$id'),
                controller: _fields[id],
                minLines: id == 'bio' ? 3 : 1,
                maxLines: id == 'bio' ? 6 : 2,
                keyboardType: id == 'email'
                    ? TextInputType.emailAddress
                    : id == 'phone'
                    ? TextInputType.phone
                    : TextInputType.text,
                decoration: InputDecoration(labelText: t(en, ms)),
                validator: (v) {
                  if ((id == 'name' || id == 'school') &&
                      (v?.trim().isEmpty ?? true)) {
                    return t(
                      'Please enter this detail.',
                      'Sila isi butiran ini.',
                    );
                  }
                  if (id == 'email' &&
                      v!.isNotEmpty &&
                      !RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch(v.trim())) {
                    return t(
                      'Enter a valid email.',
                      'Masukkan e-mel yang sah.',
                    );
                  }
                  return null;
                },
              ),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          FilledButton(
            key: const Key('save-teacher-profile'),
            onPressed: _saving ? null : _save,
            child: Text(t('Save profile', 'Simpan profil')),
          ),
        ],
      ),
    ),
  );
}
