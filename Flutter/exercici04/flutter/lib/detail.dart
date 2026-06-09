
import 'package:flutter/material.dart';
import 'dart:io';

class Detail extends StatefulWidget {
  final dynamic itemData;
  final String imageUrl;
  final double imageWidth;

  const Detail({
    super.key, 
    required this.itemData, 
    required this.imageUrl, 
    required this.imageWidth
  });

  @override
  State<Detail> createState() => _DetailState();
}

class _DetailState extends State<Detail>{
  late dynamic item;
  late String imageUrl;
  late double imageWidth;

  @override
  void initState() {
    super.initState();
    item = widget.itemData;
    imageUrl = widget.imageUrl;
    imageWidth = widget.imageWidth;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Center(child: Text('Deltarune DB')),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Text(
              item["name"] as String, 
              style: TextStyle(fontSize: 24)
            ),
            // Imatge carregada des de GET /images/...
            Image.network(
              imageUrl,
              width: imageWidth,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.broken_image,
                size: 100,
                color: Colors.grey,
              ),
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return SizedBox(
                  width: imageWidth,
                  height: imageWidth,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              },
            ),
            SizedBox(height: 8),
            SizedBox(
              width: 500,
              child: Text(
                item["description"] as String,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}