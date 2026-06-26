import 'dart:async';
import 'dart:convert';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class QRCodeScreen extends StatefulWidget {

  @override
  _QRCodeScreenState createState() => _QRCodeScreenState();
}

class _QRCodeScreenState extends State<QRCodeScreen> {
  bool isLoading = true;
  bool showQRCode = false;
  String errorMessage = '';
  String shortName = '';
  String userId = '';
  String qrData = '';
  Timer? _timer;
  int _remainingTime = 300; // 5 minutes

  @override
  void initState() {
    super.initState();
    _fetchAndShowQRCode();
  }

  Future<void> _fetchAndShowQRCode() async {

    final prefs = await SharedPreferences.getInstance();
    String? school_info = prefs.getString('school_info');

    // Add null check for school_info
    if (school_info == null) {
      print('School info not found in SharedPreferences');
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      Map<String, dynamic> parsedData = json.decode(school_info);

      // Add null checks for all required fields with default values
      String teacherApkUrl = parsedData['teacherapk_url']?.toString() ?? '';
       shortName = parsedData['short_name']?.toString() ?? '';

      if (teacherApkUrl.isEmpty || shortName.isEmpty) {
        print('Required fields missing in school info');
        setState(() {
          isLoading = false;
        });
        return;
      }

      String? logUrls = prefs.getString('logUrls');
      if (logUrls == null) {
        print('Log URLs not found in SharedPreferences');
        setState(() {
          isLoading = false;
        });
        return;
      }

      Map<String, dynamic> logUrls_Paresedata = json.decode(logUrls);
      String academic_yr = logUrls_Paresedata['academic_yr']?.toString() ?? '';
      userId = logUrls_Paresedata['user_id']?.toString() ?? '';


    } catch (e) {
      print('Error parsing school info: $e');
      setState(() {
        isLoading = false;
      });
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
      showQRCode = false;
    });

    try {

      final response = await http.post(
        // Uri.parse('https://vmstest.evolvu.in/public/api/generate_token_url'),
        Uri.parse(VMS+'generate_token_url'),
        body: {
          'short_name':shortName,
          'user_id':userId
        },
      );
      print('generate_token_url Response body: ${VMS}');
      print('generate_token_url Response body: ${userId}');
      print('generate_token_url Response body: ${shortName}');
      print('generate_token_url Response body: ${response.body}');


      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['url_with_token'] != null) {
          setState(() {
            String encryptedShort = SimpleEncryptor.encrypt(shortName);
            String encryptedUser = SimpleEncryptor.encrypt(userId);

            qrData = '${data['url_with_token']}&$encryptedShort&$encryptedUser';

            showQRCode = true;
            isLoading = false;
            _remainingTime = 300;
          });
          _startCountdown();
        } else {
          setState(() {
            errorMessage = "QR Code not available. Please try again.";
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = "Failed to generate QR Code. Please try again.";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Error: $e";
        isLoading = false;
      });
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
      } else {
        timer.cancel();
        _fetchAndShowQRCode(); // Auto-refresh after 5 minutes
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onRefreshPressed() {
    _timer?.cancel();
    _fetchAndShowQRCode();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _timer?.cancel();
        Navigator.pop(context);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Center(child: Text('QR Code')),
          backgroundColor: Colors.pink,
          actions: [
            if (!isLoading && errorMessage.isEmpty)
              IconButton(
                icon: Icon(Icons.refresh),
                onPressed: _onRefreshPressed,
              ),
          ],
        ),
        body: Stack(
          children: [
            // Gradient background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.pink, Colors.blue],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 100.0),
              child: Center(
                child: isLoading
                    ? CircularProgressIndicator()
                    : showQRCode
                    ? buildQRCodeWidget()
                    : buildErrorWidget(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildQRCodeWidget() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(
            data: qrData,
            version: QrVersions.auto,
            size: 200.0,
          ),
          SizedBox(height: 20),
          Text(
            'Scan the QR Code\nValid for ${_remainingTime ~/ 60}:${(_remainingTime % 60).toString().padLeft(2, '0')} minutes',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _onRefreshPressed,
            icon: Icon(Icons.refresh),
            label: Text('Refresh QR Code'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildErrorWidget() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            errorMessage,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _onRefreshPressed,
            icon: Icon(Icons.refresh),
            label: Text('Refresh QR Code'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}


class SimpleEncryptor {
  static const String _key = "mysecretkey";

  static String encrypt(String input) {
    List<int> keyBytes = utf8.encode(_key);
    List<int> inputBytes = utf8.encode(input);

    List<int> encryptedBytes = List.generate(
      inputBytes.length,
          (i) => inputBytes[i] ^ keyBytes[i % keyBytes.length],
    );

    return base64.encode(encryptedBytes);
  }

  static String decrypt(String encryptedBase64) {
    List<int> keyBytes = utf8.encode(_key);
    List<int> encryptedBytes = base64.decode(encryptedBase64);

    List<int> decryptedBytes = List.generate(
      encryptedBytes.length,
          (i) => encryptedBytes[i] ^ keyBytes[i % keyBytes.length],
    );

    return utf8.decode(decryptedBytes);
  }
}


class AESHelper {
  static final _key = encrypt.Key.fromUtf8('my32lengthsupersecretnooneknows!'); // 32 chars
  static final _iv = encrypt.IV.fromLength(16);

  static String encryptText(String plainText) {
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
    final encrypted = encrypter.encrypt(plainText, iv: _iv);
    return encrypted.base64;
  }

  static String decryptText(String encryptedText) {
    final encrypter = encrypt.Encrypter(encrypt.AES(_key));
    final decrypted = encrypter.decrypt64(encryptedText, iv: _iv);
    return decrypted;
  }
}