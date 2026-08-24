import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'content_repository.dart';

class AdminPortal extends StatelessWidget {
  const AdminPortal({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Mosqscape Admin',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF356246)),
        ),
        home: const _AuthGate(),
      );
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  final _repository = ContentRepository();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, authSnapshot) {
        final session = authSnapshot.data?.session ??
            Supabase.instance.client.auth.currentSession;
        if (session == null) return const _LoginPage();
        return FutureBuilder<bool>(
          future: _repository.isAdmin(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _AdminCheckError(
                message: snapshot.error.toString(),
                onRetry: () => setState(() {}),
              );
            }
            if (!snapshot.hasData) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            return snapshot.data!
                ? const _Dashboard()
                : const _NotAuthorisedPage();
          },
        );
      },
    );
  }
}

class _AdminCheckError extends StatelessWidget {
  const _AdminCheckError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 54),
              const SizedBox(height: 14),
              const Text('We could not verify admin access.', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
              TextButton(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('Sign out')),
            ]),
          ),
        ),
      );
}

class _LoginPage extends StatefulWidget {
  const _LoginPage();

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await Supabase.instance.client.auth
          .signInWithPassword(
            email: _email.text.trim(),
            password: _password.text,
          )
          .timeout(const Duration(seconds: 15));
      if (response.session == null) {
        setState(() => _error =
            'Your email is not confirmed yet. Confirm it in Supabase, then try again.');
        return;
      }
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } on TimeoutException {
      setState(() => _error =
          'Sign-in took too long. Check your internet connection and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              margin: const EdgeInsets.all(24),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Image.asset('assets/MSlogo.png', height: 86),
                  const SizedBox(height: 14),
                  const Text('Mosqscape Admin', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 22),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
                  const SizedBox(height: 12),
                  TextField(controller: _password, obscureText: true, onSubmitted: (_) => _signIn(), decoration: const InputDecoration(labelText: 'Password')),
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
                  const SizedBox(height: 22),
                  SizedBox(width: double.infinity, child: FilledButton(onPressed: _loading ? null : _signIn, child: Text(_loading ? 'Signing in...' : 'Sign in'))),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _NotAuthorisedPage extends StatelessWidget {
  const _NotAuthorisedPage();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.lock_outline_rounded, size: 54),
          const SizedBox(height: 12),
          const Text('This account is not an administrator.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('Sign out')),
        ])),
      );
}

class _Dashboard extends StatefulWidget {
  const _Dashboard();
  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final _repository = ContentRepository();
  late Future<List<Map<String, dynamic>>> _items;
  String _filter = 'all';

  @override
  void initState() { super.initState(); _items = _repository.fetchItems(); }
  void _reload() => setState(() => _items = _repository.fetchItems());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Mosqscape Admin'),
          actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)), TextButton.icon(onPressed: () => Supabase.instance.client.auth.signOut(), icon: const Icon(Icons.logout), label: const Text('Sign out'))],
        ),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Add content')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _items,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final items = _filter == 'all' ? snapshot.data! : snapshot.data!.where((item) => item['content_type'] == _filter).toList();
            return Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 8, children: ['all', 'mosque', 'place', 'food', 'event'].map((type) => ChoiceChip(label: Text(type == 'all' ? 'All' : '${type[0].toUpperCase()}${type.substring(1)}s'), selected: _filter == type, onSelected: (_) => setState(() => _filter = type))).toList()),
              ),
              Expanded(child: items.isEmpty ? const Center(child: Text('No content yet. Add your first item.')) : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) => _ContentTile(item: items[index], onEdit: () => _edit(items[index]), onDelete: () => _delete(items[index]['id'] as String)),
              )),
            ]);
          },
        ),
      );

  Future<void> _delete(String id) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Delete content?'), content: const Text('This cannot be undone.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete'))]));
    if (confirmed == true) { await _repository.delete(id); _reload(); }
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final changed = await showDialog<bool>(context: context, builder: (_) => _ContentEditor(item: item));
    if (changed == true) _reload();
  }
}

class _ContentTile extends StatelessWidget {
  const _ContentTile({required this.item, required this.onEdit, required this.onDelete});
  final Map<String, dynamic> item; final VoidCallback onEdit; final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: item['image_url']?.toString().isNotEmpty == true ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(item['image_url'], width: 54, height: 54, fit: BoxFit.cover)) : const CircleAvatar(child: Icon(Icons.image_outlined)),
    title: Text(item['title'] as String), subtitle: Text('${item['content_type']} • ${item['district'] ?? 'No district'}${item['is_published'] == true ? ' • Published' : ' • Draft'}'),
    trailing: Wrap(spacing: 2, children: [IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined)), IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline))]),
  ));
}

class _ContentEditor extends StatefulWidget {
  const _ContentEditor({this.item});
  final Map<String, dynamic>? item;

  @override
  State<_ContentEditor> createState() => _ContentEditorState();
}

class _ContentEditorState extends State<_ContentEditor> {
  final _repository = ContentRepository();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _category;
  late final TextEditingController _district;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _mapsUrl;
  late final TextEditingController _rating;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _website;
  late final TextEditingController _capacity;
  late final TextEditingController _yearBuilt;
  late final TextEditingController _uniqueness;
  late final TextEditingController _architecture;
  late final TextEditingController _startsAt;
  late final TextEditingController _endsAt;
  late String _type;
  late bool _published;
  String? _imageUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item ?? {};
    _title = TextEditingController(text: item['title']?.toString() ?? '');
    _description = TextEditingController(text: item['description']?.toString() ?? '');
    _category = TextEditingController(text: item['category']?.toString() ?? '');
    _district = TextEditingController(text: item['district']?.toString() ?? '');
    _latitude = TextEditingController(text: item['latitude']?.toString() ?? '');
    _longitude = TextEditingController(text: item['longitude']?.toString() ?? '');
    _mapsUrl = TextEditingController(text: item['google_maps_url']?.toString() ?? '');
    _rating = TextEditingController(text: item['rating']?.toString() ?? '');
    final details = Map<String, dynamic>.from(item['extra_details'] as Map? ?? const {});
    _address = TextEditingController(text: details['address']?.toString() ?? '');
    _phone = TextEditingController(text: details['phone']?.toString() ?? '');
    _email = TextEditingController(text: details['email']?.toString() ?? '');
    _website = TextEditingController(text: details['website']?.toString() ?? '');
    _capacity = TextEditingController(text: details['capacity']?.toString() ?? '');
    _yearBuilt = TextEditingController(text: details['year_built']?.toString() ?? '');
    _uniqueness = TextEditingController(text: details['uniqueness']?.toString() ?? '');
    _architecture = TextEditingController(text: details['architecture']?.toString() ?? '');
    _startsAt = TextEditingController(text: item['starts_at']?.toString() ?? '');
    _endsAt = TextEditingController(text: item['ends_at']?.toString() ?? '');
    _type = item['content_type']?.toString() ?? 'event';
    _published = item['is_published'] == true;
    _imageUrl = item['image_url']?.toString();
  }

  @override
  void dispose() {
    for (final controller in [_title, _description, _category, _district, _latitude, _longitude, _mapsUrl, _rating, _address, _phone, _email, _website, _capacity, _yearBuilt, _uniqueness, _architecture, _startsAt, _endsAt]) { controller.dispose(); }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    final file = result?.files.single;
    if (file?.bytes == null) return;
    setState(() => _saving = true);
    try {
      final url = await _repository.uploadImage(fileName: file!.name, bytes: file.bytes!);
      if (mounted) setState(() => _imageUrl = url);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image upload failed: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final item = <String, dynamic>{
        if (widget.item?['id'] != null) 'id': widget.item!['id'],
        'content_type': _type,
        'title': _title.text.trim(),
        'description': _emptyToNull(_description.text),
        'category': _emptyToNull(_category.text),
        'district': _emptyToNull(_district.text),
        'image_url': _imageUrl,
        'latitude': double.tryParse(_latitude.text.trim()),
        'longitude': double.tryParse(_longitude.text.trim()),
        'google_maps_url': _emptyToNull(_mapsUrl.text),
        'rating': double.tryParse(_rating.text.trim()),
        'starts_at': DateTime.tryParse(_startsAt.text.trim())?.toUtc().toIso8601String(),
        'ends_at': DateTime.tryParse(_endsAt.text.trim())?.toUtc().toIso8601String(),
        'extra_details': _type == 'mosque'
            ? {
                'address': _emptyToNull(_address.text),
                'phone': _emptyToNull(_phone.text),
                'email': _emptyToNull(_email.text),
                'website': _emptyToNull(_website.text),
                'capacity': _emptyToNull(_capacity.text),
                'year_built': _emptyToNull(_yearBuilt.text),
                'uniqueness': _emptyToNull(_uniqueness.text),
                'architecture': _emptyToNull(_architecture.text),
              }
            : <String, dynamic>{},
        'is_published': _published,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await _repository.save(item);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _emptyToNull(String value) => value.trim().isEmpty ? null : value.trim();

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.item == null ? 'Add content' : 'Edit content'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(value: _type, decoration: const InputDecoration(labelText: 'Content type'), items: const ['mosque', 'place', 'food', 'event'].map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(), onChanged: (type) => setState(() => _type = type!)),
                _field(_title, 'Title', required: true),
                _field(_description, 'Description', lines: 3),
                _field(_category, 'Category'),
                _field(_district, 'District'),
                Row(children: [Expanded(child: _field(_latitude, 'Latitude', keyboard: TextInputType.number)), const SizedBox(width: 12), Expanded(child: _field(_longitude, 'Longitude', keyboard: TextInputType.number))]),
                _field(_mapsUrl, 'Google Maps link'),
                _field(_rating, 'Rating', keyboard: const TextInputType.numberWithOptions(decimal: true)),
                if (_type == 'event') ...[
                  _field(_startsAt, 'Starts at (e.g. 2026-10-12 09:00)'),
                  _field(_endsAt, 'Ends at (e.g. 2026-10-12 17:00)'),
                ],
                if (_type == 'mosque') ...[
                  const Divider(height: 28),
                  const Align(alignment: Alignment.centerLeft, child: Text('Mosque details', style: TextStyle(fontWeight: FontWeight.w800))),
                  _field(_address, 'Address'),
                  Row(children: [Expanded(child: _field(_phone, 'Phone')), const SizedBox(width: 12), Expanded(child: _field(_email, 'Email'))]),
                  _field(_website, 'Website'),
                  Row(children: [Expanded(child: _field(_capacity, 'Capacity')), const SizedBox(width: 12), Expanded(child: _field(_yearBuilt, 'Year built'))]),
                  _field(_uniqueness, 'What makes it special', lines: 3),
                  _field(_architecture, 'Architecture', lines: 3),
                ],
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _imageUrl == null ? const Text('No image selected') : Text('Image uploaded', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700))),
                  OutlinedButton.icon(onPressed: _saving ? null : _pickImage, icon: const Icon(Icons.upload_outlined), label: const Text('Upload image')),
                ]),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Published'), subtitle: const Text('Visible in the public app'), value: _published, onChanged: (value) => setState(() => _published = value)),
              ]),
            ),
          ),
        ),
        actions: [TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save'))],
      );

  Widget _field(TextEditingController controller, String label, {bool required = false, int lines = 1, TextInputType? keyboard}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(controller: controller, maxLines: lines, keyboardType: keyboard, decoration: InputDecoration(labelText: label), validator: required ? (value) => value?.trim().isEmpty == true ? '$label is required' : null : null),
      );
}
