import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';

/// The map point of an area, from the phone's map search. The postal list's
/// own points are sometimes far off (Jaipur's Malviya Nagar sat across the
/// city), so they only serve as the fallback and as a sanity check.
///
/// Null when the search does not know the area: no answer, an answer far
/// from the listed point, or just the middle of the city.
Future<LatLng?> findAreaPoint({
  required String area,
  required String city,
  required String state,
  LatLng? listed,
}) async {
  const distance = Distance();
  try {
    final found = await locationFromAddress('$area, $city, $state, India');
    if (found.isEmpty) return null;
    final point = LatLng(found.first.latitude, found.first.longitude);
    if (listed != null &&
        distance.as(LengthUnit.Kilometer, listed, point) > 35) {
      return null;
    }
    if (area.trim().toLowerCase() != city.trim().toLowerCase()) {
      final centre = await locationFromAddress('$city, $state, India');
      if (centre.isNotEmpty &&
          distance.as(
                LengthUnit.Meter,
                LatLng(centre.first.latitude, centre.first.longitude),
                point,
              ) <
              300) {
        return null;
      }
    }
    return point;
  } catch (_) {
    return null;
  }
}
