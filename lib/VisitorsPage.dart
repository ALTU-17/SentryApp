import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'HistoryTab.dart';
import 'api.dart';
import 'main.dart';

class FatherCheckboxNotifier extends StateNotifier<bool> {
  FatherCheckboxNotifier() : super(false);

  void toggleFatherCheckbox() {
    state = !state;
  }
}

class MotherCheckboxNotifier extends StateNotifier<bool> {
  MotherCheckboxNotifier() : super(false);

  void toggleMotherCheckbox() {
    state = !state;
  }
}

class GuardianCheckboxNotifier extends StateNotifier<bool> {
  GuardianCheckboxNotifier() : super(false);

  void toggleGuardianCheckbox() {
    state = !state;
  }
}

class QRScanPage1 extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _QRScanPageState();
}

class _QRScanPageState extends State<QRScanPage1> with WidgetsBindingObserver {
  String qrCode = "";
  String academic_yr = "";
  List<Map<String, dynamic>> studentData = [];
  bool isFatherSelected = false;
  bool isMotherSelected = false;
  bool isGuardianSelected = false;
  bool _scanned = false; // To prevent multiple triggers
  String projectUrl = "";
  String parentId = "";

  late MobileScannerController controller;


  @override
  void initState() {
    super.initState();
    controller = MobileScannerController();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      controller.start(); // Restart camera when app resumes
    } else if (state == AppLifecycleState.paused) {
      controller.stop(); // Stop camera when app goes to background
    }
  }
  bool _cameraError = false;
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HistoryTab()),
        );
        return false;
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(60.0),
          child: AppBar(
            title: Text("QR Scanner"),
            elevation: 10,
            backgroundColor: Colors.pink,
            leading: IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => HistoryTab()),
                );
              },
            ),
            actions: [
              // if (_cameraError) // Only show refresh button when there's a camera error
                IconButton(
                  icon: Icon(Icons.refresh),
                  onPressed: _refreshCamera,
                ),
            ],
          ),
        ),
        // appBar: AppBar(title: Text("QR Scanner")),
        body: Stack(
          children: [
            MobileScanner(
              onDetect: (barcodeCapture) async {
                if (_scanned) return;
                final List<Barcode> barcodes = barcodeCapture.barcodes;
                if (barcodes.isNotEmpty && barcodes.first.rawValue != null && barcodes.first.rawValue!.isNotEmpty) {
                  // setState(() {
                  _scanned = true;
                  qrCode = barcodes.first.rawValue!;
                  // });

                  // Split the scanned data at the first space
                  List<String> parts = qrCode.split(' ');
                  if (parts.length < 2) {
                    Fluttertoast.showToast(msg: "Invalid QR Code format!");
                    return;
                  }

                  parentId = parts[0]; // First part is the parent ID
                  String dateTimeString = parts.sublist(1).join(' '); // Remaining part is the timestamp

                  setState(() {
                    qrCode = parentId; // Store only the parent ID
                    print('Parent ID: $qrCode');
                  });

                  // Validate the date-time part
                  bool isValid = validateDateTime(dateTimeString);
                  if (!isValid) {
                    Fluttertoast.showToast(
                      msg: "QR Code is expired! \n Please Refresh the QR Code.",
                      backgroundColor: Colors.white,
                      textColor: Colors.red,
                      toastLength: Toast.LENGTH_LONG,
                      gravity: ToastGravity.CENTER,
                      fontSize: 18.0,
                    );
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => HistoryTab()),
                    );
                    // Navigator.of(context).pop(); // Close the dialog

                    return;
                  }
                  print('Parent ID 22222: $qrCode');

                  await fetchStudentData(qrCode);
                }
              },
            ),
            // if (_scanned)
            //   Center(
            //     child: Container(
            //       color: Colors.white70,
            //       child: Padding(
            //         padding: const EdgeInsets.all(16.0),
            //         child: Text(
            //           "Processing...",
            //           style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            //         ),
            //       ),
            //     ),
            //   )
          ],
        ),
      ),
    );
  }

  void _refreshCamera() async {
    setState(() {
      _cameraError = false;
      _scanned = false;

      WidgetsFlutterBinding.ensureInitialized();
      runApp(MyApp());
    });
    // You might want to add a small delay to ensure proper reset
    await Future.delayed(Duration(milliseconds: 300));

    // The MobileScanner widget will automatically reinitialize when _cameraError becomes false
  }

  bool validateDateTime(String dateTimeString) {
    try {
      // Parse the scanned date-time string
      DateTime scannedTime = DateFormat("yyyy-MM-dd HH:mm:ss").parse(dateTimeString);

      // Get current time
      DateTime currentTime = DateTime.now();

      // Calculate time difference in minutes
      int difference = currentTime.difference(scannedTime).inMinutes;

      return difference.abs() <= 5; // Valid if within ±5 minutes
    } catch (e) {
      Fluttertoast.showToast(msg: "Invalid Date-Time format in QR!");
      return false;
    }
  }

  Future<void> fetchStudentData(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? school_info = prefs.getString('school_info');

      Map<String, dynamic> parsedData = json.decode(school_info!);

      // Access individual values from the parsed data
      String schoolId = parsedData['school_id'];
      String name = parsedData['name'];
      String shortName = parsedData['short_name'];
      String url = parsedData['url'];
      String teacherApkUrl = parsedData['teacherapk_url'];
      projectUrl = parsedData['project_url'];
      String defaultPassword = parsedData['default_password'];

      String? logUrls = prefs.getString('logUrls');

      Map<String, dynamic> logUrls_Paresedata = json.decode(logUrls!);

      // Access individual values from the parsed data
      academic_yr = logUrls_Paresedata['academic_yr'];
      String e_name = logUrls_Paresedata['name'];
      String user_id = logUrls_Paresedata['user_id'];
      String role_id = logUrls_Paresedata['role_id'];

      print('teacherApkUrl: $teacherApkUrl');
      print('projectUrl: $projectUrl'+'uploads/parent_image/f_$qrCode.jpg');
      print('URL: $url');
      // print('PID ==========>>>>>>>: $pid');

      final response = await http.post(
        Uri.parse(teacherApkUrl +
            'AdminApi/get_student_parent_data_by_qrcode_parent_id'),
        body: json.encode({
          'short_name': shortName,
          'acd_yr': academic_yr,
          'parent_id': qrCode
        }),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        // Parse JSON response
        final jsonResponse = json.decode(response.body);
        final studentList = jsonResponse['student_data'];
        setState(() {
          studentData = List<Map<String, dynamic>>.from(studentList);
          print('studentData $studentData');
        });

        // Show dialog with fetched data
        showDialog(
          context: context,
          builder: (_) {
            bool guardianExists =
                studentData[0]['guardian_name'] != null &&
                    studentData[0]['guardian_name'].toString().trim().isNotEmpty && studentData[0]['guardian_image_name'].toString().isNotEmpty;

            String imageUrl = projectUrl + 'uploads/parent_image/${studentData[0]['guardian_image_name']}';
            String cacheBustedUrl = '$imageUrl?${DateTime.now().millisecondsSinceEpoch}';


            return AlertDialog(
              title: Text(
                'Parent and Student Details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: MediaQuery
                    .of(context)
                    .size
                    .width * 10.9,
                child: SingleChildScrollView(
                  child: ProviderScope(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Display father's image and name
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              isFatherSelected = !isFatherSelected;

                              // if(isFatherSelected = true){
                              //   vistiBY = "Father";
                              // }
                              //
                              // isMotherSelected = false;
                              // isGuardianSelected = false;

                              WidgetsFlutterBinding.ensureInitialized();
                              runApp(MyApp());

                              if (isFatherSelected == true) {
                                Fluttertoast.showToast(
                                  msg: 'Father Selected',
                                  backgroundColor: Colors.black45,
                                  textColor: Colors.white,
                                  toastLength: Toast.LENGTH_SHORT,
                                  gravity: ToastGravity.CENTER,
                                );
                              }
                            });
                          },
                          child: Container(
                            color: isFatherSelected
                                ? Colors.blue
                                : Colors.transparent,
                            child: Row(
                              children: [
                                // Father's image
                                Padding(
                                  padding: const EdgeInsets.only(right: 10.0),
                                  child: Image.network(
                                    projectUrl +
                                        'uploads/parent_image/${studentData[0]['father_image_name']}?${DateTime.now().millisecondsSinceEpoch}',
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      // Handle error, for example, display a placeholder image
                                      return Image.asset(
                                        'assets/father.png',
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      );
                                    },
                                  ),
                                ),
                                // Father's name
                                Flexible(
                                  child: Text(
                                    'Father: ${studentData[0]['father_name']}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isFatherSelected
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                    overflow: TextOverflow.visible,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        // Display mother's image and name
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              // isFatherSelected = false;
                              isMotherSelected = !isMotherSelected;
                              // isGuardianSelected = false;

                              WidgetsFlutterBinding.ensureInitialized();
                              runApp(MyApp());

                              if (isMotherSelected == true) {
                                Fluttertoast.showToast(
                                  msg: 'Mother Selected',
                                  backgroundColor: Colors.black45,
                                  textColor: Colors.white,
                                  toastLength: Toast.LENGTH_SHORT,
                                  gravity: ToastGravity.CENTER,
                                );
                              }
                            });
                          },

                          child: Container(
                            color: isMotherSelected
                                ? Colors.blue
                                : Colors.transparent,
                            child: Row(
                              children: [
                                // Padding(
                                //   padding: EdgeInsets.zero,
                                //   child: Consumer(
                                //     builder: (context, ref, child) {
                                //       final isChecked = ref.watch(fatherCheckboxProvider);
                                //       return Checkbox(
                                //         value: isChecked,
                                //         onChanged: (newValue) {
                                //           ref.read(fatherCheckboxProvider.notifier).toggleFatherCheckbox();
                                //         },
                                //       );
                                //     },
                                //   ),
                                // ),

                                // Mother's image
                                Padding(
                                  padding: const EdgeInsets.only(
                                      top: 0.0, right: 10.0),
                                  child: Image.network(
                                    projectUrl +
                                        'uploads/parent_image/${studentData[0]['mother_image_name']}?${DateTime.now().millisecondsSinceEpoch}',
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      // Handle error, for example, display a placeholder image
                                      return Image.asset(
                                        'assets/mother.png',
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      );
                                    },
                                  ),
                                ),
                                // Mother's name
                                Flexible(
                                  child: Text(
                                    'Mother: ${studentData[0]['mother_name']}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isMotherSelected
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                    overflow: TextOverflow.visible,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        // Display guardian's name

                        AbsorbPointer(
                          absorbing: !guardianExists,
                          child: GestureDetector(
                          
                            onTap: () {
                              if (!guardianExists) {
                                Fluttertoast.showToast(
                                  msg: 'Guardian data is empty',
                                  backgroundColor: Colors.black45,
                                  textColor: Colors.white,
                                  toastLength: Toast.LENGTH_SHORT,
                                  gravity: ToastGravity.CENTER,
                                );
                                return;
                              }
                              setState(() {
                                isGuardianSelected = !isGuardianSelected;
                                WidgetsFlutterBinding.ensureInitialized();
                                runApp(MyApp());
                                if (isGuardianSelected == true) {
                                  Fluttertoast.showToast(
                                    msg: 'Guardian Selected',
                                    backgroundColor: Colors.black45,
                                    textColor: Colors.white,
                                    toastLength: Toast.LENGTH_SHORT,
                                    gravity: ToastGravity.CENTER,
                                  );
                                }
                              });
                            },
                            child: Container(
                              color: !guardianExists
                                  ? Colors.grey
                                  : (isGuardianSelected ? Colors.blue : Colors.transparent),
                              child: Row(
                          
                                children: [
                                  // Guardian's image
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: 0.0, right: 10.0),
                                    child: Image.network(
                                      cacheBustedUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        // Handle error, for example, display a placeholder image
                                        return Image.asset(
                                          'assets/guardian.png',
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                        );
                                      },
                                    ),
                                  ),
                                  // Guardian's name
                                  Flexible(
                                    child: Text(
                                      // '',
                                      'Guardian ( ${studentData[0]['relation']} ) : ${studentData[0]['guardian_name']}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isGuardianSelected
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                      overflow: TextOverflow.visible,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Divider(),
                        // Display each student's details
                        for (var data in studentData)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Student image
                              Padding(
                                padding: const EdgeInsets.only(top: 10.0),
                                child: Image.network(
                                  projectUrl +
                                      'uploads/student_image/${data['image_name']}?${DateTime.now().millisecondsSinceEpoch}',
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    // Handle error, for example, display a placeholder image
                                    return Image.asset(
                                      'assets/gender.png',
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    );
                                  },
                                ),
                              ),

                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                      left: 8.0, top: 4),
                                  child: Text(
                                    '${data['first_name']} ${data['mid_name']} ${data['last_name']} \nClass: ${data['class_name']}-${data['sec_name']}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isGuardianSelected
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                    overflow: TextOverflow.visible,
                                  ),
                                ),
                              ),
                              // Student name
                              // Expanded(
                              //   child: ListTile(
                              //     title: Text(
                              //       '${data['first_name']} ${data['mid_name']} ${data['last_name']}',
                              //       style: TextStyle(fontSize: 12),
                              //     ),
                              //     subtitle: Text(
                              //       'Class: ${data['class_name']}-${data['sec_name']}',style: TextStyle(fontSize: 12),
                              //     ),
                              //   ),
                              // ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    // Navigator.of(context).pop(); // Close the dialog

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => HistoryTab()),
                    );
                  },
                  child: Text('Close'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  onPressed: () {
                    // Get current date and time
                    DateTime now = DateTime.now();

                    // Format date (dd-mm-yyyy)
                    String formattedDate = DateFormat('dd-MM-yyyy').format(now);

                    // Format time (hh:mm:ss)
                    String formattedTime = DateFormat('HH:mm:ss').format(now);

                    // Print the formatted date and time
                    print('Formatted Date: $formattedDate');
                    print('Formatted Time: $formattedTime');

                    String visitBy = '';

                    if (isFatherSelected) {
                      visitBy += 'Father,';
                    }

                    if (isMotherSelected) {
                      visitBy += 'Mother,';
                    }

                    if (isGuardianSelected) {
                      visitBy += 'Guardian';
                    }

                    // Remove trailing comma, if any
                    if (visitBy.isNotEmpty && visitBy.endsWith(',')) {
                      visitBy = visitBy.substring(0, visitBy.length - 1);
                    }

                    print('Visit By: $visitBy');

                    if (visitBy.isEmpty) {
                      Fluttertoast.showToast(
                        msg: 'Please Select Parent, Who Are On Gate!!',
                        backgroundColor: Colors.black45,
                        textColor: Colors.white,
                        toastLength: Toast.LENGTH_LONG,
                        gravity: ToastGravity.CENTER,
                      );
                    } else {
                      IN(
                          teacherApkUrl,
                          shortName,
                          qrCode,
                          academic_yr,
                          formattedDate,
                          formattedTime,
                          context,
                          visitBy);
                    }
                  },
                  child: Text(
                    'IN',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],

            );
          }
        );
      } else {
        throw Exception('Failed to fetch data');
      }
    } catch (error) {
      print('Error: $error');
    }
  }

  Future<void> IN(
      String teacherApkUrl,
      String shortName,
      String qrCode,
      String academic_yr,
      String formattedDate,
      String formattedTime,
      BuildContext context,
      String visitBy,
      ) async {
    try {
      http.Response response = await http.post(
        Uri.parse(teacherApkUrl + "AdminApi/save_visitors_data"),
        body: {
          'short_name': shortName,
          'parent_id': qrCode,
          'acd_yr': academic_yr,
          'visit_date': formattedDate,
          'visit_by': visitBy,
          'visit_in_time': formattedTime
        },
      );

      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final String apiMessage = jsonResponse['message'] ?? jsonResponse['error_msg'];

        Fluttertoast.showToast(
          msg: apiMessage,
          backgroundColor: Colors.white,
          textColor: Colors.green,
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.CENTER,
        );

        // Navigator.of(context).pop(); // Close the dialog


        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HistoryTab()),
        );
      }
    } catch (e) {
      print('Exception: $e');
    }
  }
}