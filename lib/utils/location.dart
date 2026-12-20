import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  LocationException(this.message);

  @override
  String toString() => message;
}

// pyta o zgode i zwraca aktualna pozycje
// jak sie nie da, rzuca LocationException z tekstem dla uzytkownika
Future<Position> getMyPosition() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException('Lokalizacja jest wyłączona');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw LocationException('Brak zgody na lokalizację');
    }
    return await Geolocator.getCurrentPosition();
  } on LocationException {
    rethrow;
  } catch (e) {
    throw LocationException('Nie udało się ustalić lokalizacji');
  }
}
