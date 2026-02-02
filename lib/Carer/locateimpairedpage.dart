import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocateImpairedPage extends StatefulWidget {
  final String impairedUID;
  final String impairedName;

  const LocateImpairedPage({
    super.key,
    required this.impairedUID,
    required this.impairedName,
  });

  @override
  State<LocateImpairedPage> createState() => _LocateImpairedPageState();
}

class _LocateImpairedPageState extends State<LocateImpairedPage> {
  GoogleMapController? _mapController;
  StreamSubscription<DocumentSnapshot>? _locationStream;

  LatLng? _currentLocation;
  String _lastUpdated = "Fetching location…";
  String _address = "Fetching address…";

  @override
  void initState() {
    super.initState();
    _listenToUserLocation();
  }

  @override
  void dispose() {
    _locationStream?.cancel();
    super.dispose();
  }

  // 🔵 FIXED — LISTEN TO /users/uid/location INSTEAD OF /locations/
  void _listenToUserLocation() {
    _locationStream = FirebaseFirestore.instance
        .collection("users")
        .doc(widget.impairedUID)
        .snapshots()
        .listen((doc) {
          if (!doc.exists) return;

          final data = doc.data()!;
          final loc = data["location"];

          if (loc == null ||
              loc["latitude"] == null ||
              loc["longitude"] == null) {
            return;
          }

          double lat = (loc["latitude"] as num).toDouble();
          double lng = (loc["longitude"] as num).toDouble();

          setState(() {
            _currentLocation = LatLng(lat, lng);
            _address = loc["address"] ?? "No address available";

            if (loc["timestamp"] is Timestamp) {
              _lastUpdated = (loc["timestamp"] as Timestamp)
                  .toDate()
                  .toString();
            } else {
              _lastUpdated = "Just now";
            }
          });

          if (_mapController != null && mounted) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLng(_currentLocation!),
            );
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Locate ${widget.impairedName}",
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.red.shade700,
      ),

      body: _currentLocation == null
          ? const Center(
              child: Text(
                "Waiting for impaired user's location…",
                style: TextStyle(fontSize: 16),
              ),
            )
          : Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _currentLocation!,
                    zoom: 17,
                  ),
                  markers: {
                    Marker(
                      markerId: const MarkerId("impaired"),
                      position: _currentLocation!,
                      infoWindow: InfoWindow(
                        title: widget.impairedName,
                        snippet: _address,
                      ),
                    ),
                  },
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                ),

                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Card(
                    color: Colors.white,
                    elevation: 6,
                    shadowColor: Colors.black54,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            "${widget.impairedName}'s Location",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            "Address:\n$_address",
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 10),

                          Text(
                            "Last updated:\n$_lastUpdated",
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
