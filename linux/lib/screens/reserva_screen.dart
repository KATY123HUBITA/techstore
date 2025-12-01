import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/prestamo.dart';
import '../services/prestamo_service.dart';
import '../services/equipo_service.dart';

class ReservaScreen extends StatefulWidget {
  final String usuario;
  final String? equipoId;

  const ReservaScreen({super.key, required this.usuario, this.equipoId});

  @override
  State<ReservaScreen> createState() => _ReservaScreenState();
}

class _ReservaScreenState extends State<ReservaScreen> {
  final TextEditingController proyectoCtrl = TextEditingController();
  File? _justificante;
  bool _loading = false;
  double _uploadProgress = 0.0;

  Future<void> _pickJustificante() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => _justificante = File(file.path));
  }

  Future<String?> _uploadJustificante(File file) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('justificantes/${DateTime.now().millisecondsSinceEpoch}.jpg');

    final uploadTask = ref.putFile(file);
    // Ensure file exists
    if (!file.existsSync()) {
      throw Exception('Justificante file does not exist: ${file.path}');
    }

    // Listen progress
    final sub = uploadTask.snapshotEvents.listen((event) {
      if (event.totalBytes > 0) {
        final progress = event.bytesTransferred / event.totalBytes;
        debugPrint('Upload progress: ${(progress * 100).toStringAsFixed(1)}%');
        if (mounted) setState(() => _uploadProgress = progress);
      }
    }, onError: (e) {
      debugPrint('Upload snapshot error: $e');
    });

    try {
      debugPrint('Starting upload to ${ref.fullPath}');
      final snap = await uploadTask;
      debugPrint('Upload completed, getting download URL');
      final url = await snap.ref.getDownloadURL();
      await sub.cancel();
      if (mounted) setState(() => _uploadProgress = 0.0);
      debugPrint('Download URL: $url');
      return url;
    } on FirebaseException catch (fe) {
      debugPrint('FirebaseException uploading justificante: ${fe.code} ${fe.message}');
      try { await sub.cancel(); } catch (_) {}
      rethrow;
    } catch (e) {
      debugPrint('Unexpected error uploading justificante: $e');
      try { await sub.cancel(); } catch (_) {}
      rethrow;
    }
  }

  Future<void> _confirmReserva() async {
    if (proyectoCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ingrese el nombre del proyecto")));
      return;
    }

    setState(() => _loading = true);

    String justificanteUrl = '';
    if (_justificante != null) {
      try {
        justificanteUrl = (await _uploadJustificante(_justificante!)) ?? '';
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error subiendo justificante: $e')));
          setState(() => _loading = false);
        }
        return;
      }
    }

    final prestamo = Prestamo(
      id: '',
      equipoId: widget.equipoId ?? '',
      proyecto: proyectoCtrl.text,
      fechaSalida: DateTime.now(),
      justificanteUrl: justificanteUrl,
      usuario: widget.usuario,
      estadoPrestamo: 'Prestado',
    );

    try {
      final service = Provider.of<PrestamoService>(context, listen: false);
      final idNuevo = await service.crearPrestamo(prestamo);

      if ((widget.equipoId ?? '').isNotEmpty) {
        final eqService = Provider.of<EquipoService>(context, listen: false);
        await eqService.setDisponibilidad(widget.equipoId!, false, prestamoId: idNuevo);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Reserva creada')));
      Navigator.pop(context);
    } on FirebaseException catch (fe) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Firebase error creando reserva: ${fe.code} - ${fe.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error creando reserva: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Reservar Equipo")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: proyectoCtrl,
              decoration: const InputDecoration(
                  labelText: "Proyecto", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text("Adjuntar Justificante"),
              onPressed: _pickJustificante,
            ),
            if (_justificante != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Archivo seleccionado', style: TextStyle(color: Colors.blue)),
                    if (_uploadProgress > 0 && _uploadProgress < 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: LinearProgressIndicator(value: _uploadProgress),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 25),
            _loading
                ? const LinearProgressIndicator()
                : ElevatedButton(
                    onPressed: _confirmReserva,
                    child: const Text("Confirmar Reserva"),
                  ),
          ],
        ),
      ),
    );
  }
}
