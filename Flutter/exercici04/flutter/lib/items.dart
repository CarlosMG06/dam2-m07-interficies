
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'detail.dart';

const String serverUrl = 'http://localhost:3000';

class Items extends StatefulWidget {
  final String jsonFileName;

  const Items({super.key, required this.jsonFileName});

  @override
  State<Items> createState() => _ItemsState();
}

class _ItemsState extends State<Items> {
  List<dynamic> jsonData = [];
  bool _isLoading = true;
  String? _error;
  late ScrollController _horizontalScrollController;
  
  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _loadItems();
  }
  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  // POST /items
  Future<void> _loadItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await http.post(
        Uri.parse('$serverUrl/items'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'category': widget.jsonFileName.toLowerCase()}),
      );
      if (response.statusCode == 200) {
        setState(() {
          jsonData = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load items: ${response.statusCode}';
          _isLoading = false;
        }); 
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading items: $e';
        _isLoading = false;
      });
    }
  }

  // GET /images/:category/:filename
  String _imageUrl(String filename) {
    return '$serverUrl/images/${widget.jsonFileName.toLowerCase()}/$filename';
  }

  double get _imageWidth => 
    widget.jsonFileName.toLowerCase() == 'locations' ? 360.0 : 120.0;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Center(child: Text('Deltarune DB')),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: <Widget>[
            if (_isLoading)
              const CircularProgressIndicator()
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(fontSize: 18, color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadItems,
                      child: const Text('Retry'),
                    ),
                  ]
                ),
              )
            else ...[
              // Títol de la categoria
              Text(
                widget.jsonFileName,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(height: 8),
              // Llista horizontal d'items
              Expanded(
                child: Scrollbar(
                  controller: _horizontalScrollController,
                  thumbVisibility: true,
                  child: ListView(
                    controller: _horizontalScrollController,
                    scrollDirection: Axis.horizontal,
                    shrinkWrap: true,
                    children: jsonData.map((item) {
                      final imageUrl = _imageUrl(item['image'] as String);
                      return SizedBox(
                        width: _imageWidth,
                        child: TextButton(
                          onPressed: () => _showDetail(item, imageUrl),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item['name'] as String,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 16),
                              ),
                              // Imagen cargada desde GET /images/...
                              Image.network(
                                imageUrl,
                                width: _imageWidth,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.broken_image,
                                  size: _imageWidth * 0.6,
                                  color: Colors.grey,
                                ),
                                loadingBuilder: (_, child, progress) {
                                  if (progress == null) return child;
                                  return SizedBox(
                                    width: _imageWidth,
                                    height: _imageWidth,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ],
        ),
      )
    );
  }

  void _showDetail(dynamic itemData, String imageUrl) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Detail(
            itemData: itemData, 
            imageUrl: imageUrl, 
            imageWidth: _imageWidth
          )
        )
      );
  }
}