import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/media_repository.dart';
import '../data/models/note.dart';
import 'media_event.dart';
import 'media_state.dart';

class MediaBloc extends Bloc<MediaEvent, MediaState> {
  MediaBloc(this._repo) : super(const MediaState()) {
    on<NotesLoaded>(_onLoaded);
    on<PhotoRequested>(_onPhoto);
    on<RecordToggled>(_onRecordToggled);
    on<PlayToggled>(_onPlayToggled);
    on<PlaybackFinished>(_onPlaybackFinished);
    on<NoteDeleted>(_onDeleted);
  }

  final MediaRepository _repo;

  // ---------- TAHAP 1 ----------
  Future<void> _onLoaded(NotesLoaded event, Emitter<MediaState> emit) async {
    emit(state.copyWith(status: MediaStatus.loading));
    try {
      final root = await _repo.rootPath();
      final notes = await _repo.loadNotes();
      emit(state.copyWith(
        status: MediaStatus.success,
        rootPath: root,
        notes: notes,
        error: null,
      ));
    } catch (err) {
      emit(state.copyWith(status: MediaStatus.failure, error: '$err'));
    }
  }

  Future<void> _onPhoto(PhotoRequested event, Emitter<MediaState> emit) async {
    emit(state.copyWith(status: MediaStatus.loading));
    try {
      final note = await _repo.capturePhoto(event.source);
      if (note == null) {
        // Dibatalkan pengguna: daftar tidak berubah.
        emit(state.copyWith(status: MediaStatus.success));
        return;
      }
      final updated = [...state.notes, note];
      await _repo.saveNotes(updated);
      emit(state.copyWith(
        status: MediaStatus.success,
        notes: updated,
        error: null,
      ));
    } catch (err) {
      emit(state.copyWith(status: MediaStatus.failure, error: '$err'));
    }
  }

  // ---------- TAHAP 2 ----------
  Future<void> _onRecordToggled(
      RecordToggled event, Emitter<MediaState> emit) async {
    final recordingId = state.recordingNoteId;
    // Sedang merekam catatan lain: abaikan.
    if (recordingId != null && recordingId != event.noteId) return;

    try {
      if (recordingId == null) {
        // ----- MULAI merekam -----
        // Reset error agar pesan yang sama tetap memunculkan SnackBar lagi.
        emit(state.copyWith(error: null));
        if (state.playingNoteId != null) {
          await _repo.stopPlayback();
          emit(state.copyWith(playingNoteId: null));
        }
        final started = await _repo.startRecording();
        if (!started) {
          emit(state.copyWith(
            status: MediaStatus.failure,
            error: 'Izin mikrofon ditolak. Aktifkan lewat Pengaturan.',
          ));
          return;
        }
        emit(state.copyWith(
          status: MediaStatus.success,
          recordingNoteId: event.noteId,
        ));
      } else {
        // ----- BERHENTI merekam -----
        final relative = await _repo.stopRecording();
        if (relative == null) {
          emit(state.copyWith(
            status: MediaStatus.failure,
            recordingNoteId: null,
            error: 'Rekaman gagal disimpan.',
          ));
          return;
        }
        final updated = <Note>[];
        for (final n in state.notes) {
          if (n.id == recordingId) {
            final old = n.audio;
            if (old != null && old != relative) {
              await _repo.deleteFile(old);
            }
            updated.add(n.copyWith(audio: relative));
          } else {
            updated.add(n);
          }
        }
        await _repo.saveNotes(updated);
        emit(state.copyWith(
          status: MediaStatus.success,
          notes: updated,
          recordingNoteId: null,
          error: null,
        ));
      }
    } catch (err) {
      emit(state.copyWith(
        status: MediaStatus.failure,
        error: '$err',
        recordingNoteId: null,
      ));
    }
  }

  Future<void> _onPlayToggled(
      PlayToggled event, Emitter<MediaState> emit) async {
    if (state.isRecording) return;
    try {
      if (state.playingNoteId == event.noteId) {
        await _repo.stopPlayback();
        emit(state.copyWith(playingNoteId: null));
        return;
      }
      String? audio;
      for (final n in state.notes) {
        if (n.id == event.noteId) audio = n.audio;
      }
      if (audio == null) return;
      await _repo.play(audio, onCompleted: () {
        if (!isClosed) add(PlaybackFinished());
      });
      emit(state.copyWith(playingNoteId: event.noteId, error: null));
    } catch (err) {
      emit(state.copyWith(
        status: MediaStatus.failure,
        error: '$err',
        playingNoteId: null,
      ));
    }
  }

  // ---------- TAHAP 3 ----------
  Future<void> _onDeleted(NoteDeleted event, Emitter<MediaState> emit) async {
    // Abaikan jika catatan itu sedang direkam.
    if (state.recordingNoteId == event.noteId) return;

    final matches = state.notes.where((n) => n.id == event.noteId);
    if (matches.isEmpty) return;
    final note = matches.first;

    try {
      final wasPlaying = state.playingNoteId == note.id;
      if (wasPlaying) await _repo.stopPlayback();

      await _repo.deleteFiles(note);
      final updated = state.notes.where((n) => n.id != note.id).toList();
      await _repo.saveNotes(updated);

      emit(state.copyWith(
        status: MediaStatus.success,
        notes: updated,
        playingNoteId: wasPlaying ? null : state.playingNoteId,
        error: null,
      ));
    } catch (err) {
      emit(state.copyWith(status: MediaStatus.failure, error: '$err'));
    }
  }

  @override
  Future<void> close() async {
    await _repo.dispose();
    return super.close();
  }

  // ---------- DIBERIKAN ----------
  void _onPlaybackFinished(PlaybackFinished event, Emitter<MediaState> emit) {
    emit(state.copyWith(playingNoteId: null));
  }
}
