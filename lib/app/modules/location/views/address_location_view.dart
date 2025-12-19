import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../controllers/address_location_controller.dart';
import '../../../data/models/address_model.dart';
import '../../../data/providers/address_provider.dart';

class AddressLocationView extends StatelessWidget {
  AddressLocationView({super.key});

  final locationController = Get.put(AddressLocationController());
  final addressProvider = Get.put(AddressProvider());

  final receiverCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final cityCtrl = TextEditingController();
  final postalCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tambah Alamat',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDarkMode ? Colors.pink[700] : Colors.pink[100],
        elevation: 0,
        centerTitle: true,
      ),
      body: Obx(() {
        if (locationController.isLoading.value ||
            addressProvider.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Container(
                    height: 320,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: FlutterMap(
                        mapController: locationController.mapController,
                        options: MapOptions(
                          initialCenter: locationController.mapCenter.value,
                          initialZoom: locationController.zoom.value,
                          onTap: (_, point) =>
                              locationController.onMapTap(point),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                            subdomains: const ['a', 'b', 'c'],
                          ),
                          Obx(() {
                            final loc =
                                locationController.selectedLocation.value;
                            if (loc == null) return const SizedBox();

                            return MarkerLayer(
                              markers: [
                                Marker(
                                  point: loc,
                                  width: 50,
                                  height: 50,
                                  child: const Icon(
                                    Icons.location_on,
                                    color: Colors.red,
                                    size: 50,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 28,
                    top: 28,
                    child: Column(
                      children: [
                        _mapActionButton(
                          icon: Icons.add,
                          onPressed: () {
                            locationController.zoom.value =
                                (locationController.zoom.value + 1)
                                    .clamp(1.0, 18.0);
                            locationController.mapController.move(
                                locationController.mapCenter.value,
                                locationController.zoom.value);
                          },
                        ),
                        const SizedBox(height: 8),
                        _mapActionButton(
                          icon: Icons.remove,
                          onPressed: () {
                            locationController.zoom.value =
                                (locationController.zoom.value - 1)
                                    .clamp(1.0, 18.0);
                            locationController.mapController.move(
                                locationController.mapCenter.value,
                                locationController.zoom.value);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail Pengiriman',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _field(receiverCtrl, 'Nama Penerima', Icons.person_outline),
                    _field(phoneCtrl, 'No HP', Icons.phone_android_outlined,
                        type: TextInputType.phone),
                    _field(addressCtrl, 'Alamat Lengkap', Icons.map_outlined),
                    Row(
                      children: [
                        Expanded(
                            child: _field(
                                cityCtrl, 'Kota', Icons.location_city_outlined)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _field(postalCtrl, 'Kode Pos',
                                Icons.mark_as_unread_outlined,
                                type: TextInputType.number)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 2,
                        ),
                        onPressed: () async {
                          final loc = locationController.selectedLocation.value;
                          if (loc == null) {
                            Get.snackbar('Error', 'Silakan pilih lokasi di peta',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.red,
                                colorText: Colors.white);
                            return;
                          }

                          final address = Address(
                            id: 0,
                            receiverName: receiverCtrl.text,
                            phoneNumber: phoneCtrl.text,
                            address: addressCtrl.text,
                            city: cityCtrl.text,
                            postalCode: postalCtrl.text,
                            latitude: loc.latitude,
                            longitude: loc.longitude,
                          );

                          await locationController.saveAddress(address);
                          Get.back();
                        },
                        child: const Text(
                          'Simpan Alamat',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _mapActionButton({required IconData icon, required VoidCallback onPressed}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 4,
          )
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.pink),
        onPressed: onPressed,
        constraints: const BoxConstraints(),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: c,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          filled: true,
          fillColor: Colors.grey.withValues(alpha: 0.05),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.pink),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}