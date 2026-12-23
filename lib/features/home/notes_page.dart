import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/domain/groups.dart';
import 'package:note_keeper/app/domain/notes.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/features/home/home_scaffold.dart';
import 'package:note_keeper/features/home/note_search.dart';
import 'package:note_keeper/features/widgets/modified_date_text.dart';
import 'package:note_keeper/features/widgets/responsive_grid.dart';
import 'package:note_keeper/l10n/l10n.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key, required this.groupId, this.noteId});

  final String groupId;
  final String? noteId;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _notes = locator<INoteRepository>();
  final _groups = locator<INoteGroupRepository>();
  final _categories = locator<INoteCategoryRepository>();
  final _account = locator<IAccountService>();
  final _revealed = <String, String>{};
  final _revealing = <String>{};
  late Future<NoteGroups?> _groupFuture;
  List<Notes> _items = [];
  String? _openedNoteId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _groupFuture = _load(widget.groupId);
  }

  @override
  void didUpdateWidget(covariant NotesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) {
      _items = [];
      _revealed.clear();
      _revealing.clear();
      _openedNoteId = null;
      _groupFuture = _load(widget.groupId);
    } else if (oldWidget.noteId != widget.noteId) {
      _openedNoteId = null;
    }
  }

  Future<NoteGroups?> _load(String groupId) async {
    final session = await _account.checkSessionFromStoredToken();
    if (session.status != AuthStatus.authenticated) return null;
    final group = await _groups.getGroupById(groupId);
    if (group == null) return null;
    final category = await _categories.findById(group.categoriesId);
    if (category == null || category.userId != session.account.id) return null;
    final items = await _notes.getAll(groupId);
    if (mounted && widget.groupId == groupId) _items = items.toList();
    return group;
  }

  Future<String?> _reveal(Notes note) async {
    final l10n = context.l10n;
    final session = await _account.checkSessionFromStoredToken();
    if (session.status != AuthStatus.authenticated) {
      throw LocalizedException(l10n.sessionExpired);
    }
    final group = await _groups.getGroupById(note.groupsId);
    final category = group == null
        ? null
        : await _categories.findById(group.categoriesId);
    if (category == null || category.userId != session.account.id) {
      throw LocalizedException(l10n.noteUnavailable);
    }
    return _notes.revealContent(note.id);
  }

  Future<void> _toggleReveal(Notes note) async {
    if (_revealed.containsKey(note.id)) {
      setState(() => _revealed.remove(note.id));
      return;
    }
    setState(() => _revealing.add(note.id));
    try {
      final content = await _reveal(note);
      if (!mounted || widget.groupId != note.groupsId) return;
      if (content == null) {
        _error(context.l10n.noteNotDecrypted);
      } else {
        setState(() => _revealed[note.id] = content);
      }
    } catch (error) {
      if (mounted) _error(context.l10n.noteDecryptFailed(error));
    } finally {
      if (mounted) setState(() => _revealing.remove(note.id));
    }
  }

  void _error(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _view(Notes note) {
    showDialog<void>(
      context: context,
      builder: (context) => _NoteViewer(note: note, reveal: _reveal),
    );
  }

  Future<void> _refresh() async {
    final groupId = widget.groupId;
    final items = await _notes.getAll(groupId);
    if (!mounted || widget.groupId != groupId) return;
    setState(() {
      _items = items.toList();
      _revealed.clear();
    });
  }

  Future<void> _edit([Notes? note]) async {
    final groupId = widget.groupId;
    final l10n = context.l10n;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _NoteEditor(
        note: note,
        reveal: _reveal,
        save: (result) async {
          if (!mounted || widget.groupId != groupId) {
            throw LocalizedException(l10n.groupClosed);
          }
          final draft = Notes()
            ..id = note?.id ?? ''
            ..groupsId = groupId
            ..title = result.title
            ..description = result.description
            ..content = result.content
            ..isEncrypted = result.encrypted;
          final saved = note == null
              ? await _notes.createNote(draft)
              : await _notes.updateNote(
                  draft,
                  preserveEncryptedContent: result.preserveEncryptedContent,
                );
          if (saved == null) {
            throw LocalizedException(l10n.noteRejected);
          }
        },
      ),
    );
    if (saved != true || !mounted || widget.groupId != groupId) return;
    setState(() => _busy = true);
    try {
      await _refresh();
    } catch (error) {
      if (mounted) _error(context.l10n.noteSavedReloadFailed(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Notes note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteNoteTitle),
        content: Text(context.l10n.deleteNoteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || widget.groupId != note.groupsId) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await _notes.deleteNote(note.id)) {
        if (mounted) _error(context.l10n.noteNotDeleted);
      } else {
        await _refresh();
      }
    } catch (error) {
      if (mounted) _error(context.l10n.noteDeleteFailed(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<NoteGroups?>(
    future: _groupFuture,
    builder: (context, snapshot) {
      final group = snapshot.data;
      final ready =
          snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError &&
          group != null;
      if (ready && widget.noteId != null && widget.noteId != _openedNoteId) {
        final noteId = widget.noteId!;
        _openedNoteId = noteId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || widget.noteId != noteId) return;
          final matches = _items.where((note) => note.id == noteId);
          if (matches.isEmpty) {
            _error(context.l10n.noteNotFound);
          } else {
            _view(matches.first);
          }
        });
      }

      return HomeScaffold(
        title: Text(
          group == null ? context.l10n.notes : '${group.name} (${_items.length})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onBack: () => context.go(
          group == null ? '/home' : '/groups/${group.categoriesId}',
        ),
        actions: [
          NoteSearchButton(
            categoryId: group?.categoriesId,
            groupId: widget.groupId,
            enabled: ready,
            onSelected: _view,
          ),
          IconButton(
            tooltip: context.l10n.addNote,
            onPressed: !ready || _busy ? null : () => _edit(),
            icon: const Icon(Icons.add),
          ),
        ],
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : snapshot.hasError
            ? Center(child: Text(context.l10n.notesLoadFailed(snapshot.error!)))
            : group == null
            ? Center(child: Text(context.l10n.groupNotFound))
            : _items.isEmpty
            ? Center(child: Text(context.l10n.emptyNotes))
            : ResponsiveGrid(
                itemHeight: 244,
                scaledTextLines: 5,
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final note = _items[index];
                  final revealed = _revealed[note.id];
                  return Card(
                    margin: const EdgeInsets.all(8),
                    child: InkWell(
                      onTap: () => _view(note),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            title: Text(
                              note.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: note.description?.isNotEmpty == true
                                ? Text(
                                    note.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            trailing: note.isEncrypted
                                ? const Icon(Icons.lock_outline)
                                : null,
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                note.isEncrypted
                                    ? (revealed ?? '••••••••')
                                    : note.content,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: ModifiedDateText(note.updatedAt),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _CopyNoteMenu(
                                title: note.title,
                                content: note.isEncrypted
                                    ? revealed
                                    : note.content,
                              ),
                              if (note.isEncrypted)
                                IconButton(
                                  tooltip: revealed == null
                                      ? context.l10n.showContent
                                      : context.l10n.hideContent,
                                  onPressed: _revealing.contains(note.id)
                                      ? null
                                      : () => _toggleReveal(note),
                                  icon: Icon(
                                    revealed == null
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                ),
                              IconButton(
                                tooltip: context.l10n.editNote,
                                onPressed: _busy ? null : () => _edit(note),
                                icon: const Icon(Icons.edit),
                              ),
                              IconButton(
                                tooltip: context.l10n.deleteNote,
                                onPressed: _busy ? null : () => _delete(note),
                                icon: const Icon(Icons.delete),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      );
    },
  );
}

class _NoteViewer extends StatefulWidget {
  const _NoteViewer({required this.note, required this.reveal});

  final Notes note;
  final Future<String?> Function(Notes) reveal;

  @override
  State<_NoteViewer> createState() => _NoteViewerState();
}

class _NoteViewerState extends State<_NoteViewer> {
  String? _content;
  bool _loading = false;
  String? _error;

  Future<void> _toggle() async {
    if (_content != null) {
      setState(() => _content = null);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = await widget.reveal(widget.note);
      if (!mounted) return;
      setState(() {
        _content = content;
        if (content == null) _error = context.l10n.noteNotDecrypted;
      });
    } catch (error) {
      if (mounted) setState(() => _error = context.l10n.noteDecryptFailed(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.note.title),
        if (widget.note.description?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              widget.note.description!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
      ],
    ),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.note.isEncrypted
                  ? (_content ?? '••••••••')
                  : widget.note.content,
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      _CopyNoteMenu(
        title: widget.note.title,
        content: widget.note.isEncrypted ? _content : widget.note.content,
      ),
      if (widget.note.isEncrypted)
        IconButton(
          tooltip: _content == null ? context.l10n.showContent : context.l10n.hideContent,
          onPressed: _loading ? null : _toggle,
          icon: Icon(
            _content == null ? Icons.visibility : Icons.visibility_off,
          ),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.close),
      ),
    ],
  );
}

enum _CopyNoteField { title, content }

class _CopyNoteMenu extends StatelessWidget {
  const _CopyNoteMenu({required this.title, required this.content});

  final String title;
  final String? content;

  Future<void> _copy(BuildContext context, _CopyNoteField field) async {
    final text = field == _CopyNoteField.title ? title : content;
    if (text == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              field == _CopyNoteField.title
                  ? context.l10n.titleCopied
                  : context.l10n.contentCopied,
            ),
          ),
        );
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.copyFailed(error.message ?? error.code),
          ),
        ),
      );
    } on MissingPluginException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.clipboardUnavailable)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<_CopyNoteField>(
    tooltip: context.l10n.copyNote,
    icon: const Icon(Icons.copy),
    onSelected: (field) => _copy(context, field),
    itemBuilder: (context) => [
      PopupMenuItem(
        value: _CopyNoteField.title,
        child: Text(context.l10n.copyTitle),
      ),
      PopupMenuItem(
        value: _CopyNoteField.content,
        enabled: content != null,
        child: Text(context.l10n.copyContent),
      ),
    ],
  );
}

class _NoteDraft {
  const _NoteDraft(
    this.title,
    this.description,
    this.content,
    this.encrypted,
    this.preserveEncryptedContent,
  );
  final String title;
  final String description;
  final String content;
  final bool encrypted;
  final bool preserveEncryptedContent;
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({
    required this.note,
    required this.reveal,
    required this.save,
  });
  final Notes? note;
  final Future<String?> Function(Notes) reveal;
  final Future<void> Function(_NoteDraft) save;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.note?.title ?? '');
  late final _description = TextEditingController(
    text: widget.note?.description ?? '',
  );
  late final _content = TextEditingController(
    text: widget.note?.isEncrypted == true ? '' : widget.note?.content ?? '',
  );
  late bool _encrypted = widget.note?.isEncrypted ?? false;
  late bool _unlocked = widget.note?.isEncrypted != true;
  late bool _visible = _unlocked;
  bool _loading = false;
  String? _errorMessage;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      await widget.save(
        _NoteDraft(
          _title.text.trim(),
          _description.text.trim(),
          _content.text,
          _encrypted,
          !_unlocked,
        ),
      );
      if (mounted) {
        setState(() => _loading = false);
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = context.l10n.noteSaveFailed(error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (_visible) {
      setState(() => _visible = false);
      return;
    }
    if (_unlocked) {
      setState(() => _visible = true);
      return;
    }
    setState(() => _loading = true);
    try {
      final content = await widget.reveal(widget.note!);
      if (!mounted) return;
      if (content == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.noteNotDecrypted)),
        );
      } else {
        setState(() {
          _content.text = content;
          _unlocked = true;
          _visible = true;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.noteDecryptFailed(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.note == null ? context.l10n.newNote : context.l10n.editNoteTitle),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: context.l10n.title),
                validator: (value) => value == null || value.trim().isEmpty
                    ? context.l10n.titleRequired
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                decoration: InputDecoration(labelText: context.l10n.description),
                maxLength: 255,
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              if (_visible)
                TextFormField(
                  controller: _content,
                  decoration: InputDecoration(labelText: context.l10n.content),
                  minLines: 3,
                  maxLines: 8,
                )
              else
                ListTile(
                  title: Text(context.l10n.content),
                  subtitle: Text('••••••••'),
                ),
              const SizedBox(height: 8),
              if (widget.note?.isEncrypted == true)
                IconButton(
                  tooltip: _visible ? context.l10n.hideContent : context.l10n.showContent,
                  onPressed: _loading ? null : _toggle,
                  icon: Icon(
                    _visible ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              SwitchListTile(
                title: Text(context.l10n.encryptNote),
                value: _encrypted,
                onChanged: !_unlocked
                    ? null
                    : (value) => setState(() => _encrypted = value),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _loading ? null : () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      ElevatedButton(
        onPressed: _loading ? null : _save,
        child: Text(context.l10n.save),
      ),
    ],
  );
}
