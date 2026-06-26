import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
// import 'dart:convert';
import 'package:http/http.dart' as http;
// import 'package:qr/HistoryTab.dart';
// import 'package:qr/api.dart';
// import 'package:qr/login.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'HistoryTab.dart';
import 'api.dart';
import 'login.dart';
//
// import 'QR_Code_Scanner.dart';
// import 'demo.dart';

class ApiService {
  static const String apiUrl = 'https://api.aceventura.in/demo/evolvuURL/get_url';

  // Function to call the API and process the response
  Future<String> fetchUrl() async {
    try {
      // Make the GET request
      final response = await http.get(Uri.parse(GET_URL));

      // Check if the request was successful (status code 200)
      if (response.statusCode == 200) {
        // Get the response body
        String responseBody = response.body;

        // Remove double quotes from the response
        String baseUrl = responseBody.replaceAll('"', '');

        // Unescape the JSON string (replace \/ with /)
        baseUrl = baseUrl.replaceAll(r'\/', '/');
        print('get_url Response body: ${baseUrl}');

        return baseUrl;
      } else {
        // Handle non-200 status codes
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (error) {
      // Handle any errors that occur during the request
      throw Exception('Error: $error');
    }
  }
}

class SchoolInfo {
  final String schoolId;
  final String name;
  final String shortName;
  final String url;
  final String teacherApkUrl;
  final String projectUrl;
  final String defaultPassword;

  SchoolInfo({
    required this.schoolId,
    required this.name,
    required this.shortName,
    required this.url,
    required this.teacherApkUrl,
    required this.projectUrl,
    required this.defaultPassword,
  });

  factory SchoolInfo.fromJson(Map<String, dynamic> json) {
    return SchoolInfo(
      schoolId: json['school_id'],
      name: json['name'],
      shortName: json['short_name'],
      url: json['url'],
      teacherApkUrl: json['teacherapk_url'],
      projectUrl: json['project_url'],
      defaultPassword: json['default_password'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'school_id': schoolId,
      'name': name,
      'short_name': shortName,
      'url': url,
      'teacherapk_url': teacherApkUrl,
      'project_url': projectUrl,
      'default_password': defaultPassword,
    };
  }
}

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LoginDemo(),
    );
  }
}

class LoginDemo extends StatefulWidget {
  @override
  _LoginDemoState createState() => _LoginDemoState();
}

class _LoginDemoState extends State<LoginDemo> {
  TextEditingController email = TextEditingController();
  bool shouldShowText = false;
  bool shouldShowText2 = false;
  bool _isLoading = false; // Add this line
  String BaseURl = "";

  @override
  void initState() {
    super.initState();
    checkLoginStatus();
    getURL();
  }

  Future<void> getURL() async {

    final apiService = ApiService();
    // final packageInfo = await PackageInfo.fromPlatform();
    // packageInfoVar = packageInfo.version;
    try {
      // Call the API and get the cleaned response
      BaseURl = await apiService.fetchUrl();
      print('BaseURl Cleaned URL: $BaseURl');

    } catch (error) {
      // Handle any errors
      print('BaseURl Error: $error');
    }
  }

  void loginfun(String emailstr) async {
    setState(() {
      _isLoading = true; // Start the loading indicator
    });

    try {
      http.Response response = await http.post(
        Uri.parse(BaseURl+'validate_security_user'),
        body: {'user_id': emailstr},
      );

      print('Response status code: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('Success');

        if (response.body.length < 30) {
          Fluttertoast.showToast(
            msg: 'Invalid User ID!!',
            backgroundColor: Colors.black45,
            textColor: Colors.white,
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.CENTER,
          );
        } else {
          setState(() {
            shouldShowText = false;
          });

          SchoolInfo schoolInfo = SchoolInfo.fromJson(jsonDecode(response.body));
          String schoolInfoJson = jsonEncode(schoolInfo.toJson());
          print('school $schoolInfoJson');

          SharedPreferences prefs = await SharedPreferences.getInstance();
          prefs.setString('school_info', schoolInfoJson);

          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Login(emailstr)),
          );
        }
      } else {
        setState(() {
          shouldShowText = true;
        });
        print('Failed');
      }
    } catch (e) {
      print('Exception: $e');
    } finally {
      setState(() {
        _isLoading = false; // Stop the loading indicator
      });
    }
  }

  void checkLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    if (isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HistoryTab()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/img.png', // Replace with your background image
              fit: BoxFit.cover,
            ),
            Container(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 60),
                    Image.asset(
                      'assets/logo.png', // Replace with your logo image
                      width: 200,
                      height: 140,
                    ),
                    SizedBox(height: 60),
                    Text(
                      'Smart QR code scanner',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                    SizedBox(height: 60),
                    Text(
                      'v1.1.2',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 180),
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 40),
                      padding: EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: TextField(
                        controller: email,
                        decoration: InputDecoration(
                          hintText: 'Username',
                          hintStyle: TextStyle(color: Colors.grey),
                          prefixIcon: Icon(Icons.person_outline),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    SizedBox(height: 5),
                    Visibility(
                      visible: shouldShowText,
                      child: Text(
                        'Invalid UserId!!!',
                        style: TextStyle(
                          color: Colors.deepOrangeAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Visibility(
                      visible: shouldShowText2,
                      child: Text(
                        'Please Enter User Name!!',
                        style: TextStyle(
                          color: Colors.deepOrangeAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: 40),
                    _isLoading
                        ? CircularProgressIndicator() // Show progress indicator when loading
                        : Container(
                      height: 40,
                      width: 180,
                      decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(20)),
                      child: TextButton(
                        onPressed: () {
                          if (email.text.toString().isEmpty) {
                            setState(() {
                              shouldShowText2 = true;
                            });

                            Fluttertoast.showToast(
                              msg: 'Please Enter User Name!!',
                              backgroundColor: Colors.black45,
                              textColor: Colors.white,
                              toastLength: Toast.LENGTH_LONG,
                              gravity: ToastGravity.CENTER,
                            );
                          } else {
                            setState(() {
                              shouldShowText2 = false;
                            });
                            loginfun(email.text.toString());
                          }
                        },
                        child: Text(
                          'Next',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 60.0),
                      child: Text(
                        'aceventuraservices@gmail.com',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
