import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/wine.dart';
import '../models/tasting_note.dart';

class StorageService {
  final _firestore = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference get _catalog =>
      _firestore.collection('users').doc(_uid).collection('catalog');

  CollectionReference get _cellar =>
      _firestore.collection('users').doc(_uid).collection('cellar');

  CollectionReference get _notes =>
      _firestore.collection('users').doc(_uid).collection('tastingNotes');

  // ── Catálogo personal ────────────────────────────────────────────────────

  Future<List<Wine>> getCatalog() async {
    final snap = await _catalog.orderBy('name').get();
    return snap.docs
        .map((d) => Wine.fromFirestore(d.id, d.data() as Map<String, dynamic>))
        .toList();
  }

  String newWineId() => _catalog.doc().id;

  Future<void> addWineToCatalog(Wine wine) async {
    final docRef = wine.id.isEmpty ? _catalog.doc() : _catalog.doc(wine.id);
    await docRef.set(wine.toFirestore());
  }

  Future<void> updateWineInCatalog(Wine wine) async {
    await _catalog.doc(wine.id).set(wine.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteWineFromCatalog(String wineId) async {
    await Future.wait([
      _catalog.doc(wineId).delete(),
      _cellar.doc(wineId).delete(),  // limpia también de bodega si estaba
    ]);
  }

  Future<void> seedCatalog(List<Wine> wines) async {
    final batch = _firestore.batch();
    for (final wine in wines) {
      batch.set(_catalog.doc(wine.id), wine.toFirestore());
    }
    await batch.commit();
  }

  // ── Bodega ────────────────────────────────────────────────────────────────

  Future<List<Wine>> getCellar() async {
    final snap = await _cellar.get();
    return snap.docs
        .map((d) => Wine.fromFirestore(d.id, d.data() as Map<String, dynamic>))
        .toList();
  }

  Future<void> addToCellar(Wine wine) async {
    await _cellar.doc(wine.id).set(
          wine.copyWith(isInCellar: true, dateAdded: DateTime.now()).toFirestore(),
        );
  }

  Future<void> removeFromCellar(String wineId) async {
    await _cellar.doc(wineId).delete();
  }

  Future<bool> isInCellar(String wineId) async {
    final doc = await _cellar.doc(wineId).get();
    return doc.exists;
  }

  Future<void> forceRefreshCatalog() async {
    await _catalog.orderBy('name').get(const GetOptions(source: Source.server));
  }

  Future<void> forceRefreshCellar() async {
    await _cellar.get(const GetOptions(source: Source.server));
  }

  Future<void> forceRefreshNotes() async {
    await _notes.orderBy('date', descending: true).get(const GetOptions(source: Source.server));
  }

  Stream<List<Wine>> catalogStream() {
    return _catalog.orderBy('name').snapshots().map(
          (snap) => snap.docs
              .map((d) =>
                  Wine.fromFirestore(d.id, d.data() as Map<String, dynamic>))
              .toList(),
        );
  }

  Stream<List<Wine>> cellarStream() {
    return _cellar.snapshots().map(
          (snap) => snap.docs
              .map((d) => Wine.fromFirestore(d.id, d.data() as Map<String, dynamic>))
              .toList(),
        );
  }

  // ── Notas de cata ─────────────────────────────────────────────────────────

  Future<List<TastingNote>> getNotes() async {
    final snap = await _notes.orderBy('date', descending: true).get();
    return snap.docs
        .map((d) => TastingNote.fromFirestore(d.id, d.data() as Map<String, dynamic>))
        .toList();
  }

  String newNoteId() => _notes.doc().id;

  Future<void> addNote(TastingNote note) async {
    await _notes.doc(note.id).set(note.toFirestore());
  }

  Future<void> updateNote(TastingNote note) async {
    await _notes.doc(note.id).set(note.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteNote(String noteId) async {
    await _notes.doc(noteId).delete();
  }

  // ── Lista de deseos ──────────────────────────────────────────────────────

  CollectionReference get _wishlist =>
      _firestore.collection('users').doc(_uid).collection('wishlist');

  Stream<List<Wine>> wishlistStream() {
    return _wishlist.orderBy('name').snapshots().map(
          (snap) => snap.docs
              .map((d) => Wine.fromFirestore(d.id, d.data() as Map<String, dynamic>))
              .toList(),
        );
  }

  Future<void> addToWishlist(Wine wine) async {
    final docRef = wine.id.isEmpty ? _wishlist.doc() : _wishlist.doc(wine.id);
    await docRef.set(wine.toFirestore());
  }

  Future<void> removeFromWishlist(String wineId) async {
    await _wishlist.doc(wineId).delete();
  }

  Future<void> moveWishlistToCatalog(Wine wine) async {
    await Future.wait([
      addWineToCatalog(wine),
      removeFromWishlist(wine.id),
    ]);
  }

  Stream<List<TastingNote>> notesStream() {
    return _notes.orderBy('date', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((d) => TastingNote.fromFirestore(d.id, d.data() as Map<String, dynamic>))
              .toList(),
        );
  }
}
