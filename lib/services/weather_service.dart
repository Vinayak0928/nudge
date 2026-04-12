import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WeatherInfo {
  final String city;
  final String condition; // e.g. "Clear", "Rain"
  final double tempC;

  WeatherInfo({
    required this.city,
    required this.condition,
    required this.tempC,
  });

  String toPromptString() => 'Weather in $city: $condition, ${tempC.round()}°C';
}

class WeatherService {
  static Future<WeatherInfo?> getCurrentWeather() async {
    try {
      // 1. Get GPS location
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }

      final pos = await Geolocator.getCurrentPosition();

      // 2. Call OpenWeatherMap
      final key = dotenv.env['OPENWEATHER_KEY'] ?? '';
      final url = 'https://api.openweathermap.org/data/2.5/weather'
          '?lat=${pos.latitude}&lon=${pos.longitude}&units=metric&appid=$key';

      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body);
      return WeatherInfo(
        city: data['name'],
        condition: data['weather'][0]['main'],
        tempC: (data['main']['temp'] as num).toDouble(),
      );
    } catch (e) {
      return null;
    }
  }
}
