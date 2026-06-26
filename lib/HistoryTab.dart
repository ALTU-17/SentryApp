import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:sentry_app/QR_Code.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ProfileTab.dart';
import 'Scanner.dart';
import 'VisitorsPage.dart';
import 'api.dart';

String breakTextAtSpaces(String text) {
  List<int> spaceIndices = [];
  for (int i = 0; i < text.length; i++) {
    if (text[i] == ' ') {
      spaceIndices.add(i);
    }
  }

  if (spaceIndices.length < 2) {
    return text;
  }

  int secondSpaceIndex = spaceIndices[1];
  return text.substring(0, secondSpaceIndex);
}

// Existing Visitor model for get_todays_visitors_list API
class Visitor {
  final String parentId;
  final String visit_by;
  final String guardian_name;
  final String fatherName;
  final String fatherOccupation;
  final String? fatherOfficeAddress;
  final String fatherMobile;
  final String fatherEmail;

  final String mothername;
  final String motherOccupation;
  final String? motherOfficeAddress;
  final String motherMobile;
  final String motherEmail;
  final String parentAdharNo;
  final String fatherImageName;
  final String motherImageName;
  final String visitorId;
  final String academicYear;
  final String visitDate;
  final String visitInTime;
  final String visitOutTime;

  Visitor({
    required this.parentId,
    required this.visit_by,
    required this.guardian_name,
    required this.fatherName,
    required this.fatherOccupation,
    required this.fatherOfficeAddress,
    required this.fatherMobile,
    required this.fatherEmail,
    required this.mothername,
    required this.motherOccupation,
    required this.motherOfficeAddress,
    required this.motherMobile,
    required this.motherEmail,
    required this.parentAdharNo,
    required this.fatherImageName,
    required this.motherImageName,
    required this.visitorId,
    required this.academicYear,
    required this.visitDate,
    required this.visitInTime,
    required this.visitOutTime,
  });

  factory Visitor.fromJson(Map<String, dynamic> json) {
    return Visitor(
      parentId: json['parent_id'],
      visit_by: json['visit_by'],
      guardian_name: json['guardian_name'],
      fatherName: json['father_name'],
      fatherOccupation: json['father_occupation'],
      fatherOfficeAddress: json['f_office_add'],
      fatherMobile: json['f_mobile'],
      fatherEmail: json['f_email'],
      mothername: json['mother_name'],
      motherOccupation: json['mother_occupation'],
      motherOfficeAddress: json['m_office_add'],
      motherMobile: json['m_mobile'],
      motherEmail: json['m_emailid'],
      parentAdharNo: json['parent_adhar_no'],
      fatherImageName: json['father_image_name'],
      motherImageName: json['mother_image_name'],
      visitorId: json['visitor_id'],
      academicYear: json['academic_yr'],
      visitDate: json['visit_date'],
      visitInTime: json['visit_in_time'],
      visitOutTime: json['visit_out_time'],
    );
  }
}

// New Visitor model for get_all_visitors API
class AllVisitor {
  final String visitorId;
  final String visit_id;
  final String name;
  final String mobileno;
  final String email;
  final String address;
  final String purpose;
  final String whomtomeet;
  final String? token;
  final String? tokenCreatedAt;
  final String academicYear;
  final String createdAt;
  final String updatedAt;
  final String? visitDate;
  final String? visitInTime;
  final String? visitOutTime;

  AllVisitor({
    required this.visitorId,
    required this.visit_id,
    required this.name,
    required this.mobileno,
    required this.email,
    required this.address,
    required this.purpose,
    required this.whomtomeet,
    this.token,
    this.tokenCreatedAt,
    required this.academicYear,
    required this.createdAt,
    required this.updatedAt,
    this.visitDate,
    this.visitInTime,
    this.visitOutTime,
  });

  factory AllVisitor.fromJson(Map<String, dynamic> json) {
    return AllVisitor(
      visitorId: json['visitor_id'].toString(),
      visit_id: json['visit_id'].toString(),
      name: json['name'] ?? '',
      mobileno: json['mobileno'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      purpose: json['purpose'] ?? '',
      whomtomeet: json['whomtomeet'] ?? '',
      token: json['token'],
      tokenCreatedAt: json['token_created_at']?.toString(),
      academicYear: json['academic_yr'] ?? '',
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
      visitDate: json['visit_date']?.toString(),
      visitInTime: json['visit_in_time']?.toString(),
      visitOutTime: json['visit_out_time']?.toString(),
    );
  }
}

class HistoryTab extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _HistoryTab();
}

class _HistoryTab extends State<HistoryTab> with SingleTickerProviderStateMixin {
  int _currentIndex = 1; // Default to center page (History)
  final List<Widget> _pages = [
    QRScanPage(),
    Container(), // Placeholder for History, will be replaced
    QRCodeScreen(),
  ];
  List<Visitor> visitors = [];
  List<AllVisitor> allVisitors = [];
  bool isLoading = true;
  String academic_yr = "";
  String userId = '';

  // String shortName = "";
  bool showAllVisitors = false; // Toggle between APIs
  late TabController _tabController;
  var presscount = 0;
  int inCount = 0;
  int outCount = 0;

// or, for a boolean field: int inCount = allVisitors.where((v) => v.isIn).length;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        length: 3, vsync: this, initialIndex: 1); // History is center
    _tabController.addListener(() {
      setState(() {});
    });
    fetchVisitorData();
    fetchAllVisitorsData();
  }

  Future<void> fetchVisitorData() async {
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
      String shortName = parsedData['short_name']?.toString() ?? '';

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

      try {
        http.Response response = await http.post(
          Uri.parse(teacherApkUrl + 'AdminApi/get_todays_visitors_list'),
          body: {'short_name': shortName, 'acd_yr': academic_yr},
        );

        print('teacherApkUrl: ${teacherApkUrl}');
        print('Response status code: ${response.statusCode}');
        print('Response body: ${response.body}');

        if (response.statusCode == 200) {
          try {
            final jsonResponse = json.decode(response.body);

            // Handle case where response might not have expected structure
            if (jsonResponse['status']?.toString() == 'false') {
              setState(() {
                visitors = [];
                isLoading = false;
              });
              return;
            }

            final List<dynamic> visitorList =
                jsonResponse['visiting_data'] ?? [];
            Set<String> uniqueVisitorIds = Set<String>();
            List<Visitor> uniqueVisitors = [];

            for (var json in visitorList) {
              try {
                Visitor visitor = Visitor.fromJson(json);
                if (!uniqueVisitorIds.contains(visitor.visitorId)) {
                  uniqueVisitorIds.add(visitor.visitorId);
                  uniqueVisitors.add(visitor);
                }
              } catch (e) {
                print('Error parsing visitor: $e');
              }
            }

            setState(() {
              visitors = uniqueVisitors;
              isLoading = false;
            });
          } catch (e) {
            print('Error parsing response: $e');
            setState(() {
              isLoading = false;
            });
          }
        } else {
          print('API request failed with status: ${response.statusCode}');
          setState(() {
            isLoading = false;
          });
        }
      } catch (error) {
        print('Network error: $error');
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error parsing school info: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchAllVisitorsData() async {
    final prefs = await SharedPreferences.getInstance();
    String? school_info = prefs.getString('school_info');
    Map<String, dynamic> parsedData = json.decode(school_info!);

    String schoolId = parsedData['school_id'];
    String name = parsedData['name'];
    String shortName = parsedData['short_name'];
    String url = parsedData['url'];
    String teacherApkUrl = parsedData['teacherapk_url'];
    String projectUrl = parsedData['project_url'];
    String defaultPassword = parsedData['default_password'];

    try {
      setState(() {
        isLoading = true;
      });

      http.Response response = await http.post(
        Uri.parse(VMS+'get_all_visitor'),
        body: {'short_name': shortName},
      );

      print('get_all_visitors body: ${response.body}');

      if (response.statusCode == 200) {
        allVisitors.where((v) => v.visitOutTime == null).forEach((v) {
          print("Still inside: ${v.name}");
        });

        final jsonResponse = json.decode(response.body);
        final List<dynamic> visitorList = jsonResponse['data'] ?? [];

        setState(() {
          allVisitors =
              visitorList.map((json) => AllVisitor.fromJson(json)).toList();
          inCount = allVisitors.where((v) => v.visitInTime == null).length;
          outCount = allVisitors
              .where((v) => v.visitOutTime == null && v.visitInTime != null)
              .length;

          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
        Fluttertoast.showToast(
          msg: 'Failed to load visitors: ${response.statusCode}',
          backgroundColor: Colors.red,
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      Fluttertoast.showToast(
        msg: 'Error: ${e.toString()}',
        backgroundColor: Colors.red,
      );
    }
  }

  void toggleView() {
    setState(() {
      showAllVisitors = !showAllVisitors;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await SystemChannels.platform.invokeMethod('SystemNavigator.pop');
        exit(0);
      },
      child: DefaultTabController(
        length: 3,
        initialIndex: 1,
        child: Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(120.0),
            child: AppBar(
              elevation: 10,
              backgroundColor: Colors.pink,
              title: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.qr_code_scanner),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => QRScanPage1()),
                      );
                    },
                    color: _currentIndex == 0 ? Colors.white : Colors.black54,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'EvolvU Sentry',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "$academic_yr",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.camera_alt_rounded, size: 30),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => QRScanPage1()),
                      );
                    },
                  ),
                  // Only show toggle on History tab (index 1)
                  if (_tabController.index == 1)
                    Stack(
                      children: [
                        IconButton(
                          icon: Icon(
                            showAllVisitors ? Icons.list : Icons.today,
                            size: 30,
                          ),
                          onPressed: toggleView,
                          tooltip: "Toggle History View",
                        ),
                        if (inCount > 0)
                          Positioned(
                            right: 0,
                            top: 4,
                            child: Container(
                              padding: EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              constraints: BoxConstraints(
                                minWidth: 16,
                                minHeight: 15,
                              ),
                              child: Text(
                                '$inCount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        if (outCount > 0)
                          Positioned(
                            left: 0,
                            top: 4,
                            child: Container(
                              padding: EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              constraints: BoxConstraints(
                                minWidth: 16,
                                minHeight: 15,
                              ),
                              child: Text(
                                '$outCount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.black54,
                labelColor: Colors.white54,
                unselectedLabelColor: Colors.black54,
                tabs: [
                  Tab(icon: Icon(Icons.person_pin_sharp), text: "Profile"),
                  Tab(icon: Icon(Icons.list_alt), text: "For Parents"),
                  Tab(icon: Icon(Icons.qr_code), text: "Visitors QR"),
                ],
              ),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              ProfileTab(),
              Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/img.png',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: isLoading
                        ? Center(child: CircularProgressIndicator())
                        : showAllVisitors
                            ? buildAllVisitorsList()
                            : buildTodayVisitorsList(),
                  ),
                ],
              ),

              QRCodeScreen(),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTodayVisitorsList() {
    return visitors.isNotEmpty
        ? ListView.builder(
            itemCount: visitors.length,
            itemBuilder: (context, index) {
              final visitor = visitors[index];
              return Container(
                margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Visit ID: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              visitor.visitorId,
                              style: TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Visit By: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              visitor.visit_by,
                              style: TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                        SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              visitor.visit_by == 'Mother'
                                  ? 'Mother Name: '
                                  : visitor.visit_by == 'Father'
                                      ? 'Father Name: '
                                      : visitor.visit_by == 'Father,Mother'
                                          ? 'Father Name: ' +
                                              "\n" +
                                              'Mother Name: '
                                          : visitor.visit_by == 'Mother,Father'
                                              ? 'Father Name: ' +
                                                  "\n" +
                                                  'Mother Name: '
                                              : visitor.visit_by == 'Guardian'
                                                  ? 'Guardian Name: '
                                                  : visitor.visit_by ==
                                                          'Father,Guardian'
                                                      ? 'Father Name:' +
                                                          "\n" +
                                                          'Guardian Name: '
                                                      : visitor.visit_by ==
                                                              'Father,Mother,Guardian'
                                                          ? 'Father Name:' +
                                                              "\n" +
                                                              'Mother Name: ' +
                                                              "\n" +
                                                              'Guardian Name: '
                                                          : visitor.visit_by ==
                                                                  'Mother,Guardian'
                                                              ? 'Mother Name:' +
                                                                  "\n" +
                                                                  'Guardian Name: '
                                                              : '',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  height: 2),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Mother',
                              child: Text(
                                breakTextAtSpaces(visitor.mothername),
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Father',
                              child: Text(
                                breakTextAtSpaces(visitor.fatherName),
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Father,Mother',
                              child: Text(
                                breakTextAtSpaces(visitor.fatherName) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.mothername),
                                style: TextStyle(fontSize: 14, height: 2),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Mother,Father',
                              child: Text(
                                breakTextAtSpaces(visitor.fatherName) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.mothername),
                                style: TextStyle(fontSize: 14, height: 2),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Guardian',
                              child: Text(
                                breakTextAtSpaces(visitor.guardian_name),
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Mother,Guardian',
                              child: Text(
                                breakTextAtSpaces(visitor.mothername) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.guardian_name),
                                style: TextStyle(fontSize: 14, height: 2),
                              ),
                            ),
                            Visibility(
                              visible:
                                  visitor.visit_by == 'Father,Mother,Guardian',
                              child: Text(
                                breakTextAtSpaces(visitor.fatherName) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.mothername) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.guardian_name),
                                style: TextStyle(fontSize: 14, height: 2),
                              ),
                            ),
                            Visibility(
                              visible: visitor.visit_by == 'Father,Guardian',
                              child: Text(
                                breakTextAtSpaces(visitor.fatherName) +
                                    "\n" +
                                    breakTextAtSpaces(visitor.guardian_name),
                                style: TextStyle(fontSize: 14, height: 2),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              'Visit Date: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              DateFormat('dd-MM-yyyy')
                                  .format(DateTime.parse(visitor.visitDate)),
                              style: TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Visit In Time: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              visitor.visitInTime,
                              style:
                                  TextStyle(fontSize: 14, color: Colors.green),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Visit Out Time: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              visitor.visitOutTime,
                              style: TextStyle(fontSize: 14, color: Colors.red),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        if (visitor.visitOutTime == '00:00:00')
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () async {
                              String visi = visitor.parentId;
                              _handleOUT(context, visi, visitor.visit_by);
                            },
                            child: Text(
                              'OUT',
                              style: TextStyle(
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          )
        : Center(
            child: Text(
              'No visitors found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
  }

  Widget buildAllVisitorsList() {
    print('Building all visitors list with ${allVisitors.length} items');

    if (allVisitors.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 50, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No visitors found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: allVisitors.length,
      itemBuilder: (context, index) {
        final visitor = allVisitors[index];
        return Card(
          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Visit ID: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black)),
                    Text('${visitor.visit_id.replaceAll(RegExp(r'[^0-9]'), '')}',
                        style: TextStyle(color: Colors.black)),

                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Text('Name: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black)),
                    Text('${visitor.name}',
                        style: TextStyle(color: Colors.black)),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Text('Mobile: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black)),
                    Text('${visitor.mobileno}',
                        style: TextStyle(color: Colors.black)),
                  ],
                ),
                SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Address: ',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      TextSpan(
                        text: ' ${visitor.address}',
                        style: TextStyle(color: Colors.black),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Purpose: ',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      TextSpan(
                        text: '${visitor.purpose}',
                        style: TextStyle(color: Colors.black),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 8),
                Row(
                  children: [
                    Text('Whom to Meet: ',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                    if (visitor.whomtomeet == 'A')
                      Text('Admin', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'B')
                      Text('Bus', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'E')
                      Text('Data Entry', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'F')
                      Text('Finance', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'L')
                      Text('Librarian', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'M')
                      Text('Managment', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'N')
                      Text('Printer', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'O')
                      Text('Owner', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'P')
                      Text('Parent', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'R')
                      Text('AceVentura Support', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'S')
                      Text('Student', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'T')
                      Text('Teacher', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'U')
                      Text('AceVentura', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'X')
                      Text('Support Staff', style: TextStyle(color: Colors.black)),
                    if (visitor.whomtomeet == 'Y')
                      Text('Security', style: TextStyle(color: Colors.black)),
                  ],
                ),
                SizedBox(height: 8),
                // if (visitor.visitDate != null)
                Row(
                  children: [
                    Text('Visit Date: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black)),
                    Text(
                      visitor.visitDate != null
                          ? DateFormat('dd-MM-yyyy')
                              .format(DateTime.parse('${visitor.visitDate}'))
                          : '',
                      style: TextStyle(color: Colors.black),
                    ),
                  ],
                ),
                SizedBox(height: 5),
                if (visitor.visitInTime != null)
                  Row(
                    children: [
                      Text('In Time: ',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                      Text(
                        ' ${visitor.visitInTime!.length > 10 ? visitor.visitInTime!.substring(11) : visitor.visitInTime}',
                        style: TextStyle(color: Colors.green),
                      ),
                    ],
                  ),
                SizedBox(height: 5),

                if (visitor.visitOutTime != null)
                  Row(
                    children: [
                      Text('Out Time: ',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                      Text(
                        ' ${visitor.visitOutTime!.length > 10 ? visitor.visitOutTime!.substring(11) : visitor.visitOutTime}',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (visitor.visitInTime == null ||
                        visitor.visitInTime!.isEmpty)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green),
                        onPressed: () =>
                            _handleAllVisitorIn(context, visitor.visitorId),
                        child:
                            Text('IN', style: TextStyle(color: Colors.white)),
                      ),
                    if (visitor.visitInTime != null &&
                        (visitor.visitOutTime == null ||
                            visitor.visitOutTime!.isEmpty))
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red),
                        onPressed: () =>
                            _handleAllVisitorOut(context, visitor.visitorId),
                        child:
                            Text('OUT', style: TextStyle(color: Colors.white)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleAllVisitorIn(BuildContext context, String visitorId) async {
    final prefs = await SharedPreferences.getInstance();

    String? school_info = prefs.getString('school_info');

    Map<String, dynamic> parsedData = json.decode(school_info!);

    // Add null checks for all required fields with default values
    String teacherApkUrl = parsedData['teacherapk_url']?.toString() ?? '';
    String shortName = parsedData['short_name']?.toString() ?? '';
    DateTime now = DateTime.now();
    String formattedDate = DateFormat('yyyy-MM-dd').format(now);
    String formattedTime = DateFormat('HH:mm:ss').format(now);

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

    try {
      final response = await http.post(
        Uri.parse(VMS+'save_intime/$visitorId}'),
        body: {
          // 'visitor_id': visitorId,
          'visit_in_time': formattedDate + " " + formattedTime,
          'short_name': shortName,
          'user_id': userId,
        },
      );

      print('Response body: ${response.body}');
      print('Response body: ${shortName}');
      print(
          'formattedDate+" "+formattedTime body: ${formattedDate + " " + formattedTime}');

      if (response.statusCode == 200) {
        Fluttertoast.showToast(
          msg: 'Visitor IN time updated successfully',
          backgroundColor: Colors.black45,
          textColor: Colors.white,
        );
        fetchAllVisitorsData(); // Refresh the list
      } else {
        Fluttertoast.showToast(
          msg: 'Failed to update IN time',
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      print('Error updating IN time: $e');
      Fluttertoast.showToast(
        msg: 'Error: $e',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }

  void _handleAllVisitorOut(BuildContext context, String visitorId) async {
    final prefs = await SharedPreferences.getInstance();

    String? school_info = prefs.getString('school_info');

    Map<String, dynamic> parsedData = json.decode(school_info!);

    // Add null checks for all required fields with default values
    String teacherApkUrl = parsedData['teacherapk_url']?.toString() ?? '';
    String shortName = parsedData['short_name']?.toString() ?? '';
    String formattedTime = DateFormat('HH:mm:ss').format(DateTime.now());
    String formattedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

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

    try {
      final response = await http.post(
        Uri.parse(VMS+'save_outtime/$visitorId'),
        body: {
          // 'visitor_id': visitorId,
          'short_name': shortName,
          'visit_out_time': formattedDate + " " + formattedTime,
          'user_id': userId,
        },
      );

      print('Response body: ${response.body}');
      print('Response body: ${shortName}');
      print(
          'formattedDate+" "+formattedTime body: ${formattedDate + " " + formattedTime}');

      if (response.statusCode == 200) {
        Fluttertoast.showToast(
          msg: 'Visitor OUT time updated successfully',
          backgroundColor: Colors.black45,
          textColor: Colors.white,
        );
        fetchAllVisitorsData(); // Refresh the list
      } else {
        Fluttertoast.showToast(
          msg: 'Failed to update OUT time',
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      print('Error updating OUT time: $e');
      Fluttertoast.showToast(
        msg: 'Error: $e',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }
}

Future<bool> _confirmOUT(BuildContext context) async {
  return await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Confirm OUT'),
          content: Text('Do you want to OUT this parent?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: Text('No'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: Text('Out', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ) ??
      false;
}

void _handleOUT(BuildContext context, String visi, String visit_by) async {
  bool confirmOUT = await _confirmOUT(context);
  if (confirmOUT) {
    DateTime now = DateTime.now();
    String formattedDate = DateFormat('dd-MM-yyyy').format(now);
    String formattedTime = DateFormat('HH:mm:ss').format(now);
    final prefs = await SharedPreferences.getInstance();

    String? school_info = prefs.getString('school_info');
    Map<String, dynamic> parsedData = json.decode(school_info!);

    String? logUrls = prefs.getString('logUrls');
    Map<String, dynamic> logUrls_Paresedata = json.decode(logUrls!);

    OUT1(
      context,
      parsedData['teacherapk_url'],
      parsedData['short_name'],
      visi,
      logUrls_Paresedata['academic_yr'],
      formattedDate,
      formattedTime,
      visit_by,
    );
  }
}

void OUT1(
    BuildContext context,
    String teacherApkUrl,
    String shortName,
    String qrCode,
    String academic_yr,
    String formattedDate,
    String formattedTime,
    String visit_by) async {
  try {
    http.Response response = await post(
      Uri.parse(teacherApkUrl + "AdminApi/" + OUTV),
      body: {
        'short_name': shortName,
        'parent_id': qrCode,
        'acd_yr': academic_yr,
        'visit_by': visit_by,
        'visit_date': formattedDate,
        'visit_out_time': formattedTime
      },
    );

    if (response.statusCode == 200) {
      Fluttertoast.showToast(
        msg: 'Parent OUT: Updated Visitors Out Time!!',
        backgroundColor: Colors.black45,
        textColor: Colors.white,
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.CENTER,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HistoryTab()),
      );
    }
  } catch (e) {
    print('Exception: $e');
  }
}
