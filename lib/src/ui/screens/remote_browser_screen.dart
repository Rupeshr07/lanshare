import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:lanshare_pin/src/providers/core_providers.dart';
import 'package:lanshare_pin/src/providers/device_list_provider.dart';
import 'package:lanshare_pin/src/providers/session_provider.dart';
import 'package:lanshare_pin/src/models/device_model.dart';
import 'package:path/path.dart' as p;

class RemoteBrowserScreen extends ConsumerStatefulWidget {
  final String deviceId;
  final String path;

  const RemoteBrowserScreen({
    super.key,
    required this.deviceId,
    required this.path,
  });

  @override
  ConsumerState<RemoteBrowserScreen> createState() => _RemoteBrowserScreenState();
}

class _RemoteBrowserScreenState extends ConsumerState<RemoteBrowserScreen> {
  late Future<List<Map<String, dynamic>>> _filesFuture;

  @override
  void initState() {
    super.initState();
    _filesFuture = _fetchFiles();
  }

  Future<List<Map<String, dynamic>>> _fetchFiles() async {
    final devices = ref.read(deviceListProvider);
    final device = devices.firstWhere(
      (d) => d.id == widget.deviceId, 
      orElse: () => throw Exception('Device not found')
    );
    final token = ref.read(sessionProvider)[widget.deviceId];
    
    if (token == null) throw Exception('Not authenticated');

    return ref.read(networkClientProvider).listFiles(
      device.ip, 
      device.port, 
      token, 
      widget.path
    );
  }

  Future<void> _showInFolder(String path) async {
    if (Platform.isWindows) {
      // explorer.exe /select,"C:\Path\To\File"
      await Process.run('explorer.exe', ['/select,', path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', ['-R', path]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [p.dirname(path)]);
    }
  }

  Future<void> _downloadFile(DeviceModel device, Map<String, dynamic> file) async {
    final token = ref.read(sessionProvider)[widget.deviceId];
    if (token == null) return;

    final client = ref.read(networkClientProvider);
    final url = client.getDownloadUrl(device.ip, device.port, token, file['path']);
    
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Downloading ${file['name']}...')),
      );

      // Get save location
      String? savePath;
      if (Platform.isAndroid || Platform.isIOS) {
        final dir = await getApplicationDocumentsDirectory(); // Or external storage
        savePath = p.join(dir.path, file['name']);
        // For better experience on Android use external storage or SAF, but simple validation first.
      } else {
        savePath = await FilePicker.platform.saveFile(
          dialogTitle: 'Save ${file['name']}',
          fileName: file['name'],
        );
      }

      if (savePath == null) return;

      final response = await http.get(Uri.parse(url), headers: {'Authorization': 'Bearer $token'});
      if (response.statusCode == 200) {
        final f = File(savePath);
        await f.writeAsBytes(response.bodyBytes);
        
        if (mounted) {
           ScaffoldMessenger.of(context).hideCurrentSnackBar();
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               backgroundColor: const Color(0xFF2A2A35),
               behavior: SnackBarBehavior.floating,
               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
               content: Row(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                   const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
                   const SizedBox(width: 12),
                   const Text('Download complete'),
                   const Spacer(),
                   TextButton(
                     onPressed: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        OpenFile.open(savePath);
                     },
                     style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                     child: const Text('Open'),
                   ),
                   TextButton(
                     onPressed: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        _showInFolder(savePath!);
                     },
                     style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                     child: const Text('Locate'),
                   ),
                 ],
               ),
             ),
           );
        }
      } else {
        throw Exception('Download failed code: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Find device again to get IP/port in case it changed (unlikely but safe)
    final devices = ref.watch(deviceListProvider);
    final device = devices.firstWhere(
      (d) => d.id == widget.deviceId,
      orElse: () => DeviceModel(id: widget.deviceId, name: 'Unknown', ip: '', port: 0),
    );

    // Theme Colors
    final bgDark = const Color(0xFF0B0D12);
    final cardBg = const Color(0xFF151725);
    final accentBlue = const Color(0xFF6C63FF);

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.path == '/' ? device.name : p.basename(widget.path),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: widget.path == '/' 
            ? IconButton(icon: const Icon(Icons.close), onPressed: () => context.go('/home'))
            : const BackButton(),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _filesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: accentBlue));
          }
          if (snapshot.hasError) {
             return Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Icon(Icons.error_outline, size: 48, color: Colors.red),
                   const SizedBox(height: 16),
                   Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.grey)),
                   const SizedBox(height: 16),
                   ElevatedButton(
                     onPressed: () => setState(() { _filesFuture = _fetchFiles(); }),
                     style: ElevatedButton.styleFrom(backgroundColor: cardBg, foregroundColor: Colors.white),
                     child: const Text('Retry'),
                   )
                 ],
               ),
             );
          }

          final files = snapshot.data ?? [];
          if (files.isEmpty) {
            return const Center(child: Text('Empty folder', style: TextStyle(color: Colors.grey)));
          }

          return LayoutBuilder(
            builder: (context, constraints) {
               final double gridWidth = constraints.maxWidth;
               // Adaptive columns: minimum 150px width
               final int crossAxisCount = (gridWidth / 160).floor().clamp(2, 6);
               
               // Use proper ScrollView padding
               return GridView.builder(
                 padding: const EdgeInsets.all(16),
                 gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                   crossAxisCount: crossAxisCount,
                   crossAxisSpacing: 12,
                   mainAxisSpacing: 12,
                   childAspectRatio: 0.85, // Taller for icon + text
                 ),
                 itemCount: files.length,
                 itemBuilder: (context, index) {
                   final file = files[index];
                   final isDir = file['type'] == 'directory';
                   
                   return Material(
                     color: Colors.transparent,
                     child: InkWell(
                       onTap: () {
                          if (isDir) {
                            final newPath = p.join(widget.path, file['name']).replaceAll('\\', '/');
                            context.push(
                              Uri(
                                path: '/remote',
                                queryParameters: {
                                  'deviceId': widget.deviceId,
                                  'path': newPath,
                                }
                              ).toString()
                            );
                          } else {
                            _downloadFile(device, file);
                          }
                       },
                       borderRadius: BorderRadius.circular(16),
                       child: Container(
                         decoration: BoxDecoration(
                           color: cardBg,
                           borderRadius: BorderRadius.circular(16),
                           border: Border.all(color: Colors.white.withOpacity(0.05)),
                         ),
                         child: Column(
                           mainAxisAlignment: MainAxisAlignment.center,
                           children: [
                             Icon(
                               isDir ? Icons.folder : Icons.insert_drive_file,
                               size: 48,
                               color: isDir ? accentBlue : Colors.grey,
                             ),
                             const SizedBox(height: 12),
                             Padding(
                               padding: const EdgeInsets.symmetric(horizontal: 12),
                               child: Text(
                                 file['name'],
                                 style: const TextStyle(
                                   color: Colors.white,
                                   fontWeight: FontWeight.w500,
                                   fontSize: 13,
                                 ),
                                 textAlign: TextAlign.center,
                                 maxLines: 2,
                                 overflow: TextOverflow.ellipsis,
                               ),
                             ),
                             if (!isDir) ...[
                               const SizedBox(height: 4),
                               Text(
                                 _formatSize(file['size']),
                                 style: const TextStyle(color: Colors.grey, fontSize: 11),
                               ),
                             ],
                           ],
                         ),
                       ),
                     ),
                   );
                 },
               );
            },
          );
        },
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
