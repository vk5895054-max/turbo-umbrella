import 'package:intl/intl.dart';

class DummyApiStore {
  DummyApiStore._() {
    reset();
  }

  static final DummyApiStore instance = DummyApiStore._();

  static const double openingCash = 250000;

  // ===================== PROFILE =====================
  late Map<String, dynamic> profile;
  late List<Map<String, dynamic>> companyProfiles;

  // ===================== JOBS / RECRUITMENT =====================
  late List<Map<String, dynamic>> jobs;
  late Map<String, List<Map<String, dynamic>>> jobApplicants;

  // ===================== SUBCONTRACT WORK POSTS =====================
  late List<Map<String, dynamic>> workPosts;
  late List<Map<String, dynamic>> workApplications;

  // ===================== APPLICANT CHATS =====================
  late Map<String, List<Map<String, dynamic>>> applicantChats;

  // ===================== PROJECTS & SITES =====================
  late List<Map<String, dynamic>> projects;
  late List<Map<String, dynamic>> sites;

  // ===================== SITE ATTENDANCE & WORKERS =====================
  late Map<String, List<Map<String, dynamic>>> workersBySite;
  late Map<String, Map<String, Map<String, Map<String, dynamic>>>> attendanceBySite;
  late Map<String, List<Map<String, dynamic>>> workerPaymentsBySite;

  // ===================== SITE INVENTORY, STOCK & REQUESTS =====================
  late Map<String, List<Map<String, dynamic>>> stockBySite;
  late Map<String, List<Map<String, dynamic>>> inventoryBySite;
  late Map<String, List<Map<String, dynamic>>> requestsBySite;

  // ===================== FLEET & LOGS =====================
  late List<Map<String, dynamic>> fleetMachines;
  late Map<String, String> machineStatus;
  late Map<String, List<Map<String, dynamic>>> fleetLogsBySite;

  // ===================== CASHBOOK, PARTIES & CASH ENTRIES =====================
  late List<Map<String, dynamic>> parties;
  late List<Map<String, dynamic>> cashEntries;
  late List<String> closedMonths;
  late List<Map<String, dynamic>> cashEdits;

  // ===================== SITE DOCUMENTS =====================
  late Map<String, List<Map<String, dynamic>>> siteDocuments;

  // ===================== TEAM & SETTINGS =====================
  late Map<String, List<Map<String, dynamic>>> teamBySite;
  late Map<String, dynamic> settings;

  // ===================== FEED / NOTIFICATIONS =====================
  late List<Map<String, dynamic>> feedPosts;
  late List<Map<String, dynamic>> notifications;
  late List<String> followedCompanies;
  late List<Map<String, dynamic>> suggestedCompanies;

  String nextId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  String _daysAgoIso(int daysAgo) {
    final d = DateTime.now().subtract(Duration(days: daysAgo));
    return DateFormat('yyyy-MM-dd').format(d);
  }

  void reset() {
    // Profile
    profile = {
      'id': '1',
      'name': 'Alex Rivera',
      'role': 'Site Manager',
      'company': 'BuildHire Construction',
      'email': 'alex@buildhire.in',
      'phone': '+91 98200 11223',
      'siteId': 'skyview-towers',
      'verificationStatus': 'verified',
    };

    companyProfiles = [
      {
        'id': '1',
        'name': 'BuildHire Construction',
        'phone': '+91 98200 11223',
        'contactPhone': '+91 98200 11223',
        'email': 'alex@buildhire.in',
        'contactEmail': 'alex@buildhire.in',
        'address': 'Plot 42, Andheri West, Mumbai',
        'city': 'Mumbai',
        'state': 'Maharashtra',
        'pincode': '400053',
        'businessType': 'Private Limited',
        'yearEstablished': 2016,
        'description':
            'Commercial & residential infrastructure, EPC contracting and site operations across Mumbai MMR.',
        'website': 'https://buildhire.in',
        'specializations': ['Civil Construction', 'High-Rise RCC', 'MEP & Finishing'],
        'operationalAreas': ['Mumbai', 'Pune', 'Thane'],
        'verificationStatus': 'verified',
        'logo': '',
        'createdAt': DateTime.now().subtract(const Duration(days: 120)).toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      },
    ];

    // Jobs
    jobs = [
      {
        'id': '1',
        'title': 'Senior Civil Engineer',
        'location': 'Mumbai, Maharashtra',
        'salary': '₹8-12 LPA',
        'type': 'Full-time',
        'category': 'Engineers',
        'experience': '5-8 years',
        'postedDate': '2 days ago',
        'description':
            'Experienced Civil Engineer for our Mumbai team to lead infrastructure projects end to end — planning through execution, coordinating site teams and stakeholders, and holding quality and safety standards.\n\nRequirements: B.Tech/M.Tech in Civil Engineering, 5-8 years of site experience, strong knowledge of construction materials and methods, and sharp problem-solving.',
        'status': 'active',
      },
      {
        'id': '2',
        'title': 'JCB Operator',
        'location': 'Pune, Maharashtra',
        'salary': '₹25,000-35,000/month',
        'type': 'Contract',
        'category': 'Operators',
        'experience': '3+ years',
        'postedDate': '5 days ago',
        'description':
            'Operate a JCB for excavation and material handling on a residential site in Pune. Valid operator licence and own safety gear required.',
        'status': 'active',
      },
      {
        'id': '3',
        'title': 'Site In-charge',
        'location': 'Bengaluru, Karnataka',
        'salary': '₹6-9 LPA',
        'type': 'Full-time',
        'category': 'Engineers',
        'experience': '4-6 years',
        'postedDate': '1 week ago',
        'description':
            'Supervise day-to-day site activity on a 12-floor residential tower, coordinate subcontractors and report progress to the project manager.',
        'status': 'active',
      },
      {
        'id': '4',
        'title': 'Dumper Driver',
        'location': 'Delhi NCR',
        'salary': '₹20,000-28,000/month',
        'type': 'Full-time',
        'category': 'Drivers',
        'experience': '2+ years',
        'postedDate': '3 days ago',
        'description':
            'Drive company dumpers between the plant and active sites in Delhi NCR. Valid HMV licence and a clean driving record required.',
        'status': 'active',
      },
      {
        'id': '5',
        'title': 'Structural Engineer',
        'location': 'Hyderabad, Telangana',
        'salary': '₹7-11 LPA',
        'type': 'Full-time',
        'category': 'Engineers',
        'experience': '4-7 years',
        'postedDate': '2 months ago',
        'description':
            'Design and review structural systems for commercial projects, including steel and RCC detailing, load calculations and site inspections.',
        'status': 'closed',
      },
      {
        'id': '6',
        'title': 'Crane Operator',
        'location': 'Chennai, Tamil Nadu',
        'salary': '₹30,000-40,000/month',
        'type': 'Contract',
        'category': 'Operators',
        'experience': '5+ years',
        'postedDate': '1 month ago',
        'description':
            'Operate a 50-tonne tower crane on a high-rise site in Chennai. Certified operator with a minimum of five years on tower cranes.',
        'status': 'closed',
      },
    ];

    jobApplicants = {
      '1': [
        {
          'id': '1:0',
          'jobId': '1',
          'name': 'Arjun Mehta',
          'email': 'arjun.mehta@email.com',
          'phone': '+91 98765 11111',
          'location': 'New Delhi',
          'experience': '8 years',
          'currentCompany': 'Delhi HVAC Solutions',
          'appliedDate': '1 day ago',
          'status': 'applied',
        },
        {
          'id': '1:1',
          'jobId': '1',
          'name': 'Priya Sharma',
          'email': 'priya.sharma@email.com',
          'phone': '+91 98765 66666',
          'location': 'Navi Mumbai, Maharashtra',
          'experience': '6 years',
          'currentCompany': 'Tata Projects',
          'appliedDate': '2 days ago',
          'status': 'shortlisted',
        },
        {
          'id': '1:2',
          'jobId': '1',
          'name': 'Divya Menon',
          'email': 'divya.menon@email.com',
          'phone': '+91 98765 10101',
          'location': 'Bengaluru, Karnataka',
          'experience': '11 years',
          'currentCompany': 'Urban Build Studio',
          'appliedDate': '3 days ago',
          'status': 'hired',
        },
      ],
      '2': [
        {
          'id': '2:0',
          'jobId': '2',
          'name': 'Sanjay Kumar',
          'email': 'sanjay.kumar@email.com',
          'phone': '+91 98765 22222',
          'location': 'Gurgaon, Haryana',
          'experience': '6 years',
          'currentCompany': 'Cool Tech Systems',
          'appliedDate': '2 days ago',
          'status': 'shortlisted',
        },
        {
          'id': '2:1',
          'jobId': '2',
          'name': 'Vikram Singh',
          'email': 'vikram.singh@email.com',
          'phone': '+91 98765 44444',
          'location': 'Faridabad, Haryana',
          'experience': '5 years',
          'currentCompany': 'Climate Control Co.',
          'appliedDate': '4 days ago',
          'status': 'applied',
        },
      ],
      '3': [
        {
          'id': '3:0',
          'jobId': '3',
          'name': 'Neha Verma',
          'email': 'neha.verma@email.com',
          'phone': '+91 98765 77777',
          'location': 'Pune, Maharashtra',
          'experience': '7 years',
          'currentCompany': 'Skyline Electricals',
          'appliedDate': '3 days ago',
          'status': 'applied',
        },
      ],
      '4': [
        {
          'id': '4:0',
          'jobId': '4',
          'name': 'Karan Malhotra',
          'email': 'karan.malhotra@email.com',
          'phone': '+91 98765 20202',
          'location': 'Chandigarh',
          'experience': '5 years',
          'currentCompany': 'Northline Carpentry',
          'appliedDate': '1 day ago',
          'status': 'applied',
        },
      ],
      '5': [],
      '6': [],
    };

    // Work Posts
    workPosts = [
      {
        'id': 'w1',
        'title': 'Brickwork — Block C, floors 4–8',
        'trade': 'Brickwork',
        'location': 'Andheri West, Mumbai',
        'scope':
            'CC block masonry for 42 flats including lintels, curing and scaffolding coordination. Material at site; labour, tools and supervision in contractor scope.',
        'budget': 1850000,
        'duration': '45 days',
        'postedAt': '2 days ago',
        'active': true,
      },
      {
        'id': 'w2',
        'title': 'Internal plaster — Tower A',
        'trade': 'Plaster Work',
        'location': 'Andheri West, Mumbai',
        'scope':
            '12 mm internal cement plaster for 96 flats, including corner beads and ceiling plaster. Finish to be approved by site engineer before measurement.',
        'budget': 720000,
        'duration': '30 days',
        'postedAt': '4 days ago',
        'active': true,
      },
      {
        'id': 'w3',
        'title': 'Paint work — common areas',
        'trade': 'Paint Work',
        'location': 'Bandra, Mumbai',
        'scope':
            'Putty, primer and two coats of emulsion across lobbies, staircases and lift lobbies for two towers. Scaffolding and access provided.',
        'budget': 340000,
        'duration': '18 days',
        'postedAt': '1 week ago',
        'active': true,
      },
      {
        'id': 'w4',
        'title': 'Tile work — clubhouse',
        'trade': 'Tile Work',
        'location': 'Kurla, Mumbai',
        'scope':
            '600×1200 vitrified flooring and anti-skid bathroom tiles for the clubhouse, including skirting and grouting. Tiles supplied by client.',
        'budget': 560000,
        'duration': '25 days',
        'postedAt': '1 week ago',
        'active': true,
      },
      {
        'id': 'w5',
        'title': 'Steel fixing — raft foundation',
        'trade': 'Steel Fixing',
        'location': 'Bandra, Mumbai',
        'scope': 'Rebar cutting, bending and tying for raft foundation and pile caps.',
        'budget': 980000,
        'duration': 'Completed',
        'postedAt': '1 month ago',
        'active': false,
      },
    ];

    // Work Applications
    workApplications = [
      {
        'id': 'wa1',
        'postId': 'w1',
        'name': 'Manoj Yadav',
        'company': 'Rajesh Labour Co.',
        'experience': '12 yrs masonry',
        'phone': '+91 98200 51101',
        'email': 'manoj@rajeshlabour.in',
        'quote': 1720000,
        'status': 'shortlisted',
        'appliedAt': 'Yesterday',
      },
      {
        'id': 'wa2',
        'postId': 'w1',
        'name': 'Anil Jha',
        'company': 'Sharma Infra',
        'experience': '9 yrs masonry',
        'phone': '+91 98200 51102',
        'email': 'anil@sharmainfra.in',
        'quote': 1810000,
        'status': 'applied',
        'appliedAt': '2 days ago',
      },
      {
        'id': 'wa3',
        'postId': 'w1',
        'name': 'Suresh Patil',
        'company': 'Patil Constructions',
        'experience': '15 yrs masonry',
        'phone': '+91 98200 51103',
        'email': 'suresh@patilconstruct.in',
        'quote': 1895000,
        'status': 'applied',
        'appliedAt': '3 days ago',
      },
      {
        'id': 'wa4',
        'postId': 'w2',
        'name': 'Ganesh Pawar',
        'company': 'Priya Contractors',
        'experience': '8 yrs plaster',
        'phone': '+91 98200 52201',
        'email': 'ganesh@priyacontractors.in',
        'quote': 690000,
        'status': 'shortlisted',
        'appliedAt': '2 days ago',
      },
      {
        'id': 'wa5',
        'postId': 'w2',
        'name': 'Vijay Shinde',
        'company': 'Shinde Interiors',
        'experience': '11 yrs plaster',
        'phone': '+91 98200 52202',
        'email': 'vijay@shindeinteriors.in',
        'quote': 705000,
        'status': 'applied',
        'appliedAt': '3 days ago',
      },
      {
        'id': 'wa6',
        'postId': 'w3',
        'name': 'Ravi Kumar',
        'company': 'Sharma Painters',
        'experience': '10 yrs painting',
        'phone': '+91 98200 53301',
        'email': 'ravi@sharmapainters.in',
        'quote': 332000,
        'status': 'hired',
        'appliedAt': '6 days ago',
      },
      {
        'id': 'wa8',
        'postId': 'w4',
        'name': 'Rohit Sharma',
        'company': 'Sharma Tiles',
        'experience': '9 yrs tiling',
        'phone': '+91 98200 54401',
        'email': 'rohit@sharmatiles.in',
        'quote': 548000,
        'status': 'shortlisted',
        'appliedAt': 'Yesterday',
      },
    ];

    // Applicant Chats
    applicantChats = {};

    // Projects
    projects = [
      {
        'id': 'skyview-residential',
        'name': 'Skyview Residential',
        'client': 'MHADA',
        'location': 'Andheri West, Mumbai',
        'siteIds': ['skyview-towers'],
      },
      {
        'id': 'metro-corridor',
        'name': 'Metro Line 3 Corridor',
        'client': 'MMRDA',
        'location': 'Bandra – Kurla, Mumbai',
        'siteIds': ['metro-line-3'],
      },
    ];

    // Sites
    sites = [
      {
        'id': 'skyview-towers',
        'projectId': 'skyview-residential',
        'name': 'Skyview Towers',
        'location': 'Andheri West, Mumbai',
        'status': 'active',
        'progress': 85,
        'manager': 'Alex Rivera',
        'startDate': '2025-09-01',
        'area': '45,000 sq.ft',
        'floors': 12,
        'type': 'Residential',
      },
      {
        'id': 'metro-line-3',
        'projectId': 'metro-corridor',
        'name': 'Metro Line 3',
        'location': 'Bandra, Mumbai',
        'status': 'active',
        'progress': 62,
        'manager': 'Priya Sharma',
        'startDate': '2024-06-15',
        'area': '2.4 km',
        'floors': 0,
        'type': 'Infrastructure',
      },
    ];

    // Workers By Site
    workersBySite = {
      'skyview-towers': [
        {
          'id': 'st1',
          'name': 'Rajesh Kumar',
          'role': 'Sr Engineer',
          'gender': 'male',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 3500,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 12},
        },
        {
          'id': 'st2',
          'name': 'Priya Sharma',
          'role': 'Site Supervisor',
          'gender': 'female',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 2800,
          'monthly': {'present': 25, 'half': 0, 'absent': 1, 'otHours': 8},
        },
        {
          'id': 'st3',
          'name': 'Sneha Reddy',
          'role': 'Safety Officer',
          'gender': 'female',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 2500,
          'monthly': {'present': 26, 'half': 0, 'absent': 0, 'otHours': 4},
        },
        {
          'id': 'st4',
          'name': 'Amit Patel',
          'role': 'Accountant',
          'gender': 'male',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 3000,
          'monthly': {'present': 23, 'half': 2, 'absent': 2, 'otHours': 0},
        },
        {
          'id': 'lb1',
          'name': 'Ramesh Yadav',
          'role': 'Helper',
          'gender': 'male',
          'kind': 'labour',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 500,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 4},
        },
        {
          'id': 'lb2',
          'name': 'Santosh Pawar',
          'role': 'Helper',
          'gender': 'male',
          'kind': 'labour',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 500,
          'monthly': {'present': 22, 'half': 2, 'absent': 3, 'otHours': 8},
        },
        {
          'id': 'lb3',
          'name': 'Manoj Yadav',
          'role': 'Mason',
          'gender': 'male',
          'kind': 'labour',
          'tradeGroup': 'Brick Work',
          'contractor': 'Rajesh Labour Co.',
          'employer': 'subcontractor',
          'dailyRate': 900,
          'monthly': {'present': 22, 'half': 3, 'absent': 3, 'otHours': 18},
        },
        {
          'id': 'lb4',
          'name': 'Suresh Patil',
          'role': 'Mason',
          'gender': 'male',
          'kind': 'labour',
          'tradeGroup': 'Brick Work',
          'contractor': 'Rajesh Labour Co.',
          'employer': 'subcontractor',
          'dailyRate': 900,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 22},
        },
        {
          'id': 'lb7',
          'name': 'Vijay Shinde',
          'role': 'Plasterer',
          'gender': 'male',
          'kind': 'labour',
          'tradeGroup': 'Plaster',
          'contractor': 'Priya Contractors',
          'employer': 'subcontractor',
          'dailyRate': 800,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 6},
        },
        {
          'id': 'st6',
          'name': 'Sanjay Mehta',
          'role': 'MEP Supervisor',
          'gender': 'male',
          'kind': 'staff',
          'payMode': 'daily',
          'tradeGroup': 'Electrical',
          'contractor': 'Sharma Electricals',
          'employer': 'subcontractor',
          'dailyRate': 3200,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 10},
        },
      ],
      'metro-line-3': [
        {
          'id': 'mt1',
          'name': 'Ravi Menon',
          'role': 'Tunnel Engineer',
          'gender': 'male',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 4200,
          'monthly': {'present': 25, 'half': 0, 'absent': 1, 'otHours': 6},
        },
        {
          'id': 'mt2',
          'name': 'Pooja Nair',
          'role': 'Site Supervisor',
          'gender': 'female',
          'kind': 'staff',
          'payMode': 'daily',
          'employer': 'company',
          'dailyRate': 3000,
          'monthly': {'present': 24, 'half': 1, 'absent': 2, 'otHours': 2},
        },
        {
          'id': 'mt3',
          'name': 'Iqbal Sheikh',
          'role': 'Tunnelling Helper',
          'gender': 'male',
          'kind': 'labour',
          'tradeGroup': 'Tunnelling',
          'contractor': 'Bandra Infra Co.',
          'employer': 'subcontractor',
          'dailyRate': 950,
          'monthly': {'present': 26, 'half': 0, 'absent': 0, 'otHours': 20},
        },
      ],
    };

    // Attendance By Site
    attendanceBySite = {
      'skyview-towers': _seedAttendance(workersBySite['skyview-towers']!),
      'metro-line-3': _seedAttendance(workersBySite['metro-line-3']!),
    };

    // Worker Payments By Site
    workerPaymentsBySite = {
      'skyview-towers': [
        {'id': 'pay1', 'workerId': 'lb1', 'kind': 'advance', 'amount': 2000, 'note': 'Peshgi for house rent', 'date':  _daysAgoIso(12)},
        {'id': 'pay2', 'workerId': 'lb3', 'kind': 'kharchi', 'amount': 500, 'note': 'Food at site', 'date':  _daysAgoIso(7)},
        {'id': 'pay3', 'workerId': 'st1', 'kind': 'advance', 'amount': 5000, 'note': 'Festival advance', 'date':  _daysAgoIso(5)},
        {'id': 'pay4', 'workerId': 'lb2', 'kind': 'final', 'amount': 4500, 'note': 'Last month final wage', 'date':  _daysAgoIso(20)},
      ],
      'metro-line-3': [
        {'id': 'pay5', 'workerId': 'mt3', 'kind': 'advance', 'amount': 1500, 'note': 'Travel advance', 'date':  _daysAgoIso(9)},
      ],
    };

    // Stock By Site
    stockBySite = {
      'skyview-towers': [
        {'id': 'sk1', 'name': 'Portland Cement OPC 53', 'category': 'Binder', 'unit': 'bags', 'quantity': 45, 'minThreshold': 20, 'unitCost': 380, 'supplier': 'UltraTech'},
        {'id': 'sk2', 'name': 'Steel Rebar 12mm', 'category': 'Metal', 'unit': 'MT', 'quantity': 8, 'minThreshold': 5, 'unitCost': 55000, 'supplier': 'Tata Steel'},
        {'id': 'sk3', 'name': 'River Sand', 'category': 'Aggregate', 'unit': 'trucks', 'quantity': 12, 'minThreshold': 10, 'unitCost': 12000, 'supplier': 'Local'},
        {'id': 'sk4', 'name': 'Binding Wire', 'category': 'Metal', 'unit': 'rolls', 'quantity': 4, 'minThreshold': 5, 'unitCost': 850, 'supplier': 'Hindustan'},
        {'id': 'sk5', 'name': 'Plywood 18mm', 'category': 'Wood', 'unit': 'sheets', 'quantity': 22, 'minThreshold': 10, 'unitCost': 1450, 'supplier': 'Greenply'},
        {'id': 'sk9', 'name': 'Red clay bricks', 'category': 'Masonry', 'unit': 'nos', 'quantity': 20000, 'minThreshold': 5000, 'unitCost': 8, 'supplier': 'Local Supplier'},
      ],
      'metro-line-3': [
        {'id': 'sk6', 'name': 'Tunnel Segment Liner', 'category': 'Precast', 'unit': 'units', 'quantity': 64, 'minThreshold': 40, 'unitCost': 18500, 'supplier': 'HCC Precast'},
        {'id': 'sk7', 'name': 'Grout Mix', 'category': 'Binder', 'unit': 'bags', 'quantity': 18, 'minThreshold': 25, 'unitCost': 620, 'supplier': 'UltraTech'},
        {'id': 'sk8', 'name': 'Rail Fastening Clip', 'category': 'Metal', 'unit': 'sets', 'quantity': 120, 'minThreshold': 80, 'unitCost': 940, 'supplier': 'Tata Steel'},
      ],
    };

    // Inventory By Site
    inventoryBySite = {
      'skyview-towers': [
        {
          'id': 'inv1',
          'kind': 'received',
          'itemName': 'Portland Cement OPC 53',
          'unit': 'bags',
          'altUnit': 'kg',
          'qty': 300,
          'altQty': 15000,
          'amount': 114000,
          'gstRate': 28,
          'transport': 6000,
          'date':  _daysAgoIso(6),
          'partyName': 'UltraTech',
          'receiverName': 'Priya Sharma',
          'receiverPhone': '+91 98200 11224',
          'note': 'GRN-2026-0089 · Block A store',
          'noteKind': 'note',
          'available': true,
          'billPaid': false,
          'review': 'checked',
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv2',
          'kind': 'received',
          'itemName': 'Steel Rebar 12mm',
          'unit': 'MT',
          'altUnit': 'kg',
          'qty': 10,
          'altQty': 10000,
          'amount': 550000,
          'gstRate': 18,
          'transport': 12000,
          'date':  _daysAgoIso(12),
          'partyName': 'Tata Steel',
          'receiverName': 'Rajesh Kumar',
          'receiverPhone': '+91 98200 11225',
          'note': 'Raft and pile cap reinforcement',
          'noteKind': 'note',
          'available': true,
          'billPaid': true,
          'review': 'checked',
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv3',
          'kind': 'received',
          'itemName': 'Red clay bricks',
          'unit': 'nos',
          'altUnit': 'nos',
          'qty': 25000,
          'altQty': 25000,
          'amount': 200000,
          'gstRate': 12,
          'transport': 5000,
          'date':  _daysAgoIso(15),
          'partyName': 'Local Supplier',
          'receiverName': 'Priya Sharma',
          'receiverPhone': '+91 98200 11224',
          'note': 'Block C masonry stock',
          'noteKind': 'note',
          'available': true,
          'billPaid': false,
          'review': 'note',
          'accountantNote':
              'Verify unloading receipt before settlement.',
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv4',
          'kind': 'issued',
          'itemName': 'Portland Cement OPC 53',
          'unit': 'bags',
          'altUnit': 'kg',
          'qty': 15,
          'altQty': 750,
          'amount': 5700,
          'gstRate': 28,
          'transport': 0,
          'date':  _daysAgoIso(3),
          'partyName': 'Rajesh Labour Co.',
          'receiverName': 'Manoj Yadav',
          'receiverPhone': '+91 98200 51101',
          'subcontractorName': 'Rajesh Labour Co.',
          'subcontractorPhone': '+91 98200 51101',
          'note': 'Block A column casting',
          'noteKind': 'issue',
          'available': false,
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv6',
          'kind': 'used',
          'itemName': 'Portland Cement OPC 53',
          'unit': 'bags',
          'altUnit': 'kg',
          'qty': 20,
          'altQty': 1000,
          'amount': 7600,
          'gstRate': 28,
          'transport': 0,
          'date':  _daysAgoIso(1),
          'partyName': 'Site consumption',
          'receiverName': 'Amit Patel',
          'receiverPhone': '+91 98200 11226',
          'note': 'Slab casting — Block A',
          'noteKind': 'note',
          'available': false,
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv8',
          'kind': 'requested',
          'itemName': 'Portland Cement OPC 53',
          'unit': 'bags',
          'altUnit': 'kg',
          'qty': 200,
          'altQty': 10000,
          'amount': 76000,
          'gstRate': 28,
          'transport': 8000,
          'date':  _daysAgoIso(0),
          'partyName': 'UltraTech',
          'receiverName': 'Priya Sharma',
          'receiverPhone': '+91 98200 11224',
          'note': 'Before Block C slab casting',
          'noteKind': 'note',
          'available': false,
          'siteId': 'skyview-towers',
        },
        {
          'id': 'inv10',
          'kind': 'transfer',
          'itemName': 'Steel Rebar 12mm',
          'unit': 'MT',
          'altUnit': 'kg',
          'qty': 2,
          'altQty': 2000,
          'amount': 110000,
          'gstRate': 18,
          'transport': 3000,
          'date':  _daysAgoIso(4),
          'partyName': 'Metro Line 3',
          'receiverName': 'Ravi Menon',
          'receiverPhone': '+91 98200 66332',
          'note': 'Transfer request to Metro Line 3 store',
          'noteKind': 'note',
          'available': false,
          'siteId': 'skyview-towers',
        },
      ],
      'metro-line-3': [
        {
          'id': 'inv11',
          'kind': 'received',
          'itemName': 'Tunnel Segment Liner',
          'unit': 'units',
          'altUnit': 'nos',
          'qty': 40,
          'altQty': 40,
          'amount': 740000,
          'gstRate': 18,
          'transport': 18000,
          'date':  _daysAgoIso(5),
          'partyName': 'HCC Precast',
          'receiverName': 'Ravi Menon',
          'receiverPhone': '+91 98200 66332',
          'note': 'Chainage 340–352 lining',
          'noteKind': 'note',
          'available': true,
          'billPaid': false,
          'review': 'checked',
          'siteId': 'metro-line-3',
        },
      ],
    };

    // Requests By Site
    requestsBySite = {
      'skyview-towers': [
        {'id': 'rq1', 'item': 'Portland Cement OPC 53', 'qty': 200, 'unit': 'bags', 'requestedBy': 'Priya Sharma', 'date':  _daysAgoIso(0), 'status': 'urgent', 'urgency': 'High'},
        {'id': 'rq2', 'item': 'Steel Rebar 12mm', 'qty': 5, 'unit': 'MT', 'requestedBy': 'Rajesh Kumar', 'date':  _daysAgoIso(1), 'status': 'pending', 'urgency': 'Normal'},
        {'id': 'rq3', 'item': 'River Sand', 'qty': 4, 'unit': 'trucks', 'requestedBy': 'Amit Patel', 'date':  _daysAgoIso(2), 'status': 'processing', 'urgency': 'Normal'},
        {'id': 'rq4', 'item': 'Binding Wire', 'qty': 20, 'unit': 'rolls', 'requestedBy': 'Sneha Reddy', 'date':  _daysAgoIso(3), 'status': 'ordered', 'urgency': 'Normal'},
        {'id': 'rq5', 'item': 'Plywood 18mm', 'qty': 30, 'unit': 'sheets', 'requestedBy': 'Rajesh Kumar', 'date':  _daysAgoIso(5), 'status': 'received', 'urgency': 'Normal'},
      ],
      'metro-line-3': [
        {'id': 'rq6', 'item': 'Grout Mix', 'qty': 40, 'unit': 'bags', 'requestedBy': 'Ravi Menon', 'date':  _daysAgoIso(2), 'status': 'urgent', 'urgency': 'High'},
      ],
    };

    // Fleet Machines
    fleetMachines = [
      {'id': 'm1', 'name': 'Tower Crane #1', 'category': 'Machinery', 'type': 'Crane', 'siteId': 'skyview-towers', 'driverName': 'Ramesh Patel', 'driverPhone': '+91 98200 11223', 'startMeter': 11240},
      {'id': 'm2', 'name': 'Tower Crane #2', 'category': 'Machinery', 'type': 'Crane', 'siteId': 'skyview-towers', 'driverName': 'Suresh Yadav', 'driverPhone': '+91 98200 44556', 'startMeter': 9980},
      {'id': 'm3', 'name': 'JCB 3DX', 'category': 'Machinery', 'type': 'Excavator', 'siteId': 'skyview-towers', 'driverName': 'Mohan Das', 'driverPhone': '+91 98200 77881', 'startMeter': 4310},
      {'id': 'e1', 'name': 'Concrete Vibrator', 'category': 'Equipment', 'type': 'Light equipment', 'siteId': 'skyview-towers', 'driverName': '', 'driverPhone': '', 'startMeter': 150},
      {'id': 'e2', 'name': 'Power Drill', 'category': 'Equipment', 'type': 'Power tool', 'siteId': 'skyview-towers', 'driverName': '', 'driverPhone': '', 'startMeter': 280},
      {'id': 'm4', 'name': 'Tunnel Boring Machine', 'category': 'Machinery', 'type': 'TBM', 'siteId': 'metro-line-3', 'driverName': 'Arun Kale', 'driverPhone': '+91 98200 66332', 'startMeter': 820},
    ];

    // Machine Status
    machineStatus = {
      'm1': 'operational',
      'm2': 'maintenance',
      'm3': 'operational',
      'e1': 'operational',
      'e2': 'operational',
      'm4': 'operational',
    };

    // Fleet Logs By Site
    fleetLogsBySite = {
      'skyview-towers': [
        {'id': 'fl1', 'machineId': 'm1', 'kind': 'note', 'title': 'Hydraulic pressure low — monitor closely', 'date':  _daysAgoIso(1), 'urgent': true, 'review': 'note', 'accountantNote': 'Check hydraulic oil vendor invoice.'},
        {'id': 'fl2', 'machineId': 'm2', 'kind': 'issue', 'title': 'Hydraulic leak on lift cylinder', 'detail': 'Severity: high', 'amount': 12000, 'vendor': 'Hydraulic Works', 'repairStatus': 'open', 'date':  _daysAgoIso(1), 'urgent': true, 'review': 'checked'},
        {'id': 'fl3', 'machineId': 'm3', 'kind': 'fuel', 'title': 'Diesel filled', 'detail': '46 L', 'litres': 46, 'amount': 4370, 'date':  _daysAgoIso(1), 'review': 'checked'},
        {'id': 'fl4', 'machineId': 'm3', 'kind': 'runtime', 'title': 'Excavation — Block B footing', 'detail': '6 hours', 'hours': 6, 'date':  _daysAgoIso(1)},
        {'id': 'fl5', 'machineId': 'e1', 'kind': 'service', 'title': 'Routine 500h service', 'amount': 3200, 'nextDue':  _daysAgoIso(-60), 'date':  _daysAgoIso(12), 'review': 'checked'},
        {'id': 'fl6', 'machineId': 'm1', 'kind': 'runtime', 'title': 'Lift concrete — Block A', 'detail': '6 hours', 'hours': 6, 'date':  _daysAgoIso(2)},
        {'id': 'fl11', 'machineId': 'm1', 'kind': 'service', 'title': '500h crane service', 'amount': 8500, 'nextDue':  _daysAgoIso(-70), 'date':  _daysAgoIso(20), 'review': 'checked'},
        {'id': 'fl12', 'machineId': 'm1', 'kind': 'repair', 'title': 'Hydraulic hose replaced', 'amount': 6200, 'vendor': 'Crane Care', 'repairStatus': 'resolved', 'date':  _daysAgoIso(9), 'review': 'checked'},
        {'id': 'fl16', 'machineId': 'm2', 'kind': 'fuel', 'title': 'Diesel filled', 'detail': '38 L', 'litres': 38, 'amount': 3610, 'date':  _daysAgoIso(1), 'review': 'checked'},
        {'id': 'fl18', 'machineId': 'm2', 'kind': 'service', 'title': 'Routine crane service', 'amount': 4500, 'nextDue':  _daysAgoIso(-40), 'date':  _daysAgoIso(18), 'review': 'checked'},
        {'id': 'fl22', 'machineId': 'm3', 'kind': 'service', 'title': 'Engine oil and filters', 'amount': 5200, 'nextDue':  _daysAgoIso(-45), 'date':  _daysAgoIso(14), 'review': 'checked'},
        {'id': 'fl23', 'machineId': 'm3', 'kind': 'repair', 'title': 'Alternator replaced', 'amount': 14500, 'vendor': 'JCB Service', 'repairStatus': 'resolved', 'date':  _daysAgoIso(7), 'review': 'checked'},
        {'id': 'fl30', 'machineId': 'e2', 'kind': 'service', 'title': 'Power tool inspection', 'amount': 900, 'nextDue':  _daysAgoIso(-30), 'date':  _daysAgoIso(20), 'review': 'checked'},
      ],
      'metro-line-3': [
        {'id': 'fl32', 'machineId': 'm4', 'kind': 'runtime', 'title': 'Boring — chainage 340 to 352', 'detail': '10 hours', 'hours': 10, 'date':  _daysAgoIso(1)},
        {'id': 'fl33', 'machineId': 'm4', 'kind': 'parts', 'title': 'Cutter head picks replaced', 'detail': '12 picks', 'amount': 48000, 'vendor': 'TBM Services', 'repairStatus': 'resolved', 'date':  _daysAgoIso(6), 'review': 'checked'},
        {'id': 'fl34', 'machineId': 'm4', 'kind': 'repair', 'title': 'Cutter head vibration', 'amount': 22000, 'vendor': 'TBM Services', 'repairStatus': 'open', 'date':  _daysAgoIso(3), 'urgent': true, 'review': 'note', 'accountantNote': 'Confirm warranty coverage.'},
        {'id': 'fl35', 'machineId': 'm4', 'kind': 'service', 'title': 'Hydraulic system service', 'amount': 38000, 'nextDue':  _daysAgoIso(-90), 'date':  _daysAgoIso(15), 'review': 'checked'},
      ],
    };

    // Parties
    parties = [
      {'id': 'mhada', 'name': 'MHADA', 'type': 'client', 'opening': 2500000},
      {'id': 'mmrda', 'name': 'MMRDA', 'type': 'client', 'opening': 850000},
      {'id': 'ultratech', 'name': 'UltraTech Cement', 'type': 'supplier', 'opening': -180000},
      {'id': 'tata-steel', 'name': 'Tata Steel', 'type': 'supplier', 'opening': -95000},
      {'id': 'rajesh-labour', 'name': 'Rajesh Labour Co.', 'type': 'contractor', 'opening': -120000},
      {'id': 'sharma-electricals', 'name': 'Sharma Electricals', 'type': 'contractor', 'opening': -45000},
      {'id': 'ramesh-yadav', 'name': 'Ramesh Yadav', 'type': 'worker', 'opening': 0},
    ];

    // Cash Entries
    cashEntries = [
      {'id': 'ce1', 'date':  _daysAgoIso(2), 'kind': 'income', 'amount': 850000, 'category': 'Running bill 12', 'partyId': 'mhada', 'note': 'Block A progress payment', 'method': 'bank', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce2', 'date':  _daysAgoIso(4), 'kind': 'income', 'amount': 320000, 'category': 'RA bill 8', 'partyId': 'mmrda', 'note': 'Metro corridor measurement', 'method': 'bank', 'siteId': 'metro-line-3', 'review': 'checked'},
      {'id': 'ce3', 'date':  _daysAgoIso(6), 'kind': 'expense', 'amount': 120000, 'category': 'Material', 'partyId': 'ultratech', 'note': '300 bags OPC 53 cement', 'method': 'bank', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce4', 'date':  _daysAgoIso(8), 'kind': 'expense', 'amount': 60000, 'category': 'Labour', 'partyId': 'rajesh-labour', 'note': 'Brickwork labour — week 4', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce5', 'date':  _daysAgoIso(10), 'kind': 'expense', 'amount': 38500, 'category': 'Wages', 'partyId': 'rajesh-labour', 'note': 'Mason wages — Block C', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'note', 'accountantNote':
          'Hazri rate should be ₹900/day for 2 masons. Verify and correct the entry.'},
      {'id': 'ce6', 'date':  _daysAgoIso(13), 'kind': 'expense', 'amount': 18000, 'category': 'Advance (peshgi)', 'partyId': 'ramesh-yadav', 'note': 'House rent advance', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'corrected', 'accountantNote':
          'Corrected from ₹15,000 after worker confirmation.'},
      {'id': 'ce7', 'date':  _daysAgoIso(15), 'kind': 'expense', 'amount': 7500, 'category': 'Fuel', 'partyId': null, 'note': 'Diesel — JCB 3DX', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce8', 'date':  _daysAgoIso(17), 'kind': 'transfer', 'amount': 100000, 'category': 'Bank deposit', 'partyId': null, 'note': 'Cash deposited to HDFC bank', 'method': 'bank', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce9', 'date':  _daysAgoIso(21), 'kind': 'expense', 'amount': 31000, 'category': 'Labour', 'partyId': 'sharma-electricals', 'note': 'Electrical labour — common areas', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce10', 'date':  _daysAgoIso(24), 'kind': 'income', 'amount': 145000, 'category': 'Material advance', 'partyId': 'mhada', 'note': 'Advance for Block B material', 'method': 'upi', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce11', 'date':  _daysAgoIso(35), 'kind': 'income', 'amount': 640000, 'category': 'RA bill 11', 'partyId': 'mhada', 'note': 'Previous month running bill', 'method': 'bank', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce12', 'date':  _daysAgoIso(40), 'kind': 'expense', 'amount': 95000, 'category': 'Material', 'partyId': 'tata-steel', 'note': 'Rebar 12mm — 1.7 MT', 'method': 'cheque', 'siteId': 'skyview-towers', 'review': 'checked'},
      {'id': 'ce13', 'date':  _daysAgoIso(45), 'kind': 'expense', 'amount': 22000, 'category': 'Site expenses', 'partyId': 'sharma-electricals', 'note': 'Temporary power connection', 'method': 'upi', 'siteId': 'skyview-towers', 'review': 'note', 'accountantNote':
          'Attach the electricity bill copy before checking.'},
      {'id': 'ce14', 'date':  _daysAgoIso(49), 'kind': 'expense', 'amount': 9800, 'category': 'Site expenses', 'partyId': null, 'note': 'Site office supplies', 'method': 'cash', 'siteId': 'skyview-towers', 'review': 'corrected', 'accountantNote':
          'Corrected bill amount from ₹9,300.'},
    ];

    // Closed Months
    closedMonths = [];

    // Cash Edits
    cashEdits = [];

    // Site Documents
    siteDocuments = {
      'skyview-towers': [
        {'id': 'doc1', 'siteId': 'skyview-towers', 'name': 'Tender · Skyview residential works', 'category': 'Drawings', 'meta': 'Tender document · Rev 2', 'date':  _daysAgoIso(2)},
        {'id': 'doc2', 'siteId': 'skyview-towers', 'name': 'Structural drawings — Block A', 'category': 'Drawings', 'meta': 'Drawing · R3', 'date':  _daysAgoIso(4)},
        {'id': 'doc3', 'siteId': 'skyview-towers', 'name': 'BOQ — finishes package', 'category': 'BOQ', 'meta': 'Bill of quantities', 'date':  _daysAgoIso(6)},
        {'id': 'doc4', 'siteId': 'skyview-towers', 'name': 'Measurement book — week 11', 'category': 'Measurement book', 'meta': 'Site MB entry', 'date':  _daysAgoIso(7)},
        {'id': 'doc5', 'siteId': 'skyview-towers', 'name': 'Variation Order #03 — Lobby flooring', 'category': 'Variations', 'meta': 'Approved variation', 'date':  _daysAgoIso(10)},
      ],
      'metro-line-3': [
        {'id': 'doc6', 'siteId': 'metro-line-3', 'name': 'Tunnel Alignment Drawing Ch 340-352', 'category': 'Drawings', 'meta': 'Drawing · R5', 'date':  _daysAgoIso(3)},
        {'id': 'doc7', 'siteId': 'metro-line-3', 'name': 'BOQ — Precast Segment Rings', 'category': 'BOQ', 'meta': 'Bill of quantities', 'date':  _daysAgoIso(8)},
      ],
    };

    // Team By Site
    teamBySite = {
      'skyview-towers': [
        {'id': 'tm1', 'name': 'Alex Rivera', 'role': 'Site Manager', 'email': 'alex@buildhire.in', 'access': 'admin'},
        {'id': 'tm2', 'name': 'Priya Sharma', 'role': 'Site Supervisor', 'email': 'priya@buildhire.in', 'access': 'edit'},
        {'id': 'tm3', 'name': 'Rajesh Kumar', 'role': 'Sr Engineer', 'email': 'rajesh@buildhire.in', 'access': 'edit'},
        {'id': 'tm4', 'name': 'Sneha Reddy', 'role': 'Safety Officer', 'email': 'sneha@buildhire.in', 'access': 'view'},
        {'id': 'tm5', 'name': 'Amit Patel', 'role': 'Accountant', 'email': 'amit@buildhire.in', 'access': 'edit'},
      ],
      'metro-line-3': [
        {'id': 'tm6', 'name': 'Priya Sharma', 'role': 'Project Lead', 'email': 'priya@buildhire.in', 'access': 'admin'},
        {'id': 'tm7', 'name': 'Ravi Menon', 'role': 'Tunnel Engineer', 'email': 'ravi@buildhire.in', 'access': 'edit'},
      ],
    };

    // Settings
    settings = {
      'urgentAlerts': true,
      'appNotifications': true,
      'whatsappNotifications': false,
      'language': 'English',
      'themeMode': 'system',
    };

    // Feed Posts
    feedPosts = [
      {
        'id': 'p1',
        'author': {'id': 'c_lt', 'fullName': 'L&T Construction', 'role': 'company'},
        'company': 'L&T Construction',
        'logo': 'L&T',
        'followers': 12500,
        'title': 'Mumbai Metro Line 3 Milestone',
        'description':
            'Proud to announce the completion of Mumbai Metro Line 3! A major milestone for the city and for everyone who worked on the tunnels, stations and systems.',
        'location': 'Mumbai, Maharashtra',
        'tags': ['Milestone', 'Metro'],
        'category': 'Milestone',
        'image':
            'https://images.unsplash.com/photo-1581094271901-8022df4466f9?w=900&q=80&auto=format&fit=crop',
        'likesCount': 1243,
        'commentsCount': 87,
        'sharesCount': 89,
        'isLiked': false,
        'verified': true,
        'createdAt': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      },
      {
        'id': 'p2',
        'author': {'id': 'c_sp', 'fullName': 'Shapoorji Pallonji', 'role': 'company'},
        'company': 'Shapoorji Pallonji',
        'logo': 'SP',
        'followers': 8900,
        'title': 'Hiring Civil Engineers in Pune',
        'description':
            "We're hiring! Looking for experienced Civil Engineers to join our team in Pune. Site execution, RCC detailing and subcontractor coordination.",
        'location': 'Pune, Maharashtra',
        'tags': ['Hiring', 'Civil'],
        'category': 'Hiring',
        'likesCount': 456,
        'commentsCount': 34,
        'sharesCount': 45,
        'isLiked': true,
        'verified': true,
        'createdAt': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
      },
      {
        'id': 'p3',
        'author': {'id': 'c_tp', 'fullName': 'Tata Projects', 'role': 'company'},
        'company': 'Tata Projects',
        'logo': 'TP',
        'followers': 15200,
        'title': 'Comprehensive Site Safety Drills',
        'description':
            'Safety first. Comprehensive safety training completed at our Bangalore site this week — harness drills, scaffolding checks and emergency response.',
        'location': 'Bengaluru, Karnataka',
        'tags': ['Safety', 'Training'],
        'category': 'Safety',
        'image':
            'https://images.unsplash.com/photo-1504917595217-d4dc5ebe6122?w=900&q=80&auto=format&fit=crop',
        'likesCount': 892,
        'commentsCount': 56,
        'sharesCount': 67,
        'isLiked': false,
        'verified': true,
        'createdAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'p4',
        'author': {'id': 'c_uc', 'fullName': 'UltraTech Cement', 'role': 'company'},
        'company': 'UltraTech Cement',
        'logo': 'UC',
        'followers': 13400,
        'title': 'Same-day OPC 53 Dispatch',
        'description':
            'New dispatch: OPC 53 grade cement now available from the Airoli plant with same-day delivery across Mumbai.',
        'location': 'Navi Mumbai, Maharashtra',
        'tags': ['Update', 'Material'],
        'category': 'Update',
        'likesCount': 318,
        'commentsCount': 21,
        'sharesCount': 18,
        'isLiked': false,
        'verified': true,
        'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 3)).toIso8601String(),
      },
    ];

    // Notifications
    notifications = [
      {
        'id': 'n1',
        'title': 'New applicant',
        'body': 'Rahul Sharma applied for Senior Civil Engineer',
        'kind': 'applicant',
        'time': '5 min ago',
        'read': false,
        'mention': false,
      },
      {
        'id': 'n2',
        'title': 'New message',
        'body': 'Anil Sharma mentioned you: "Can you confirm the supervisor rate?"',
        'kind': 'message',
        'time': '1 hour ago',
        'read': false,
        'mention': true,
      },
      {
        'id': 'n3',
        'title': 'New post',
        'body': 'Tata Projects shared a safety update',
        'kind': 'post',
        'time': '2 hours ago',
        'read': false,
        'mention': false,
      },
      {
        'id': 'n4',
        'title': 'Low stock',
        'body': 'Binding Wire is below its minimum threshold',
        'kind': 'site',
        'time': 'Today, 8:10 AM',
        'read': true,
        'mention': false,
      },
      {
        'id': 'n5',
        'title': 'Fleet note',
        'body': 'Tower Crane #1: hydraulic pressure low',
        'kind': 'site',
        'time': 'Yesterday',
        'read': true,
        'mention': false,
      },
    ];

    // Followed Companies
    followedCompanies = ['L&T Construction'];

    // Suggested Companies
    suggestedCompanies = [
      {'name': 'Adani Group', 'logo': 'AG', 'followers': '18.5K'},
      {'name': 'Hindustan Construction', 'logo': 'HC', 'followers': '7.2K'},
      {'name': 'UltraTech Cement', 'logo': 'UC', 'followers': '13.4K'},
    ];

    // Tenders
    tenders = [
      {
        'id': 't1',
        'title': 'Brickwork & RCC Finishing — Skyview Block C',
        'description':
            'CC block masonry & plastering for 42 flats including lintels, curing, and scaffolding coordination.',
        'status': 'open',
        'budget': 1850000,
        'budgetMin': 1700000,
        'budgetMax': 1850000,
        'durationDays': 45,
        'location': 'Andheri West, Mumbai',
        'site': {'name': 'Skyview Towers', 'city': 'Mumbai', 'state': 'Maharashtra'},
        'roles': [
          {'trade': 'Mason', 'workersRequired': 16, 'wagePerDay': 900},
          {'trade': 'Helper', 'workersRequired': 12, 'wagePerDay': 500},
        ],
        'applicationCount': 0,
        'createdAt': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      },
      {
        'id': 't2',
        'title': 'Electrical & Common Area Wiring — Tower A & B',
        'description':
            'Complete LT cabling, DB dressing, earthing and common area lighting fixture installation.',
        'status': 'open',
        'budget': 720000,
        'budgetMin': 650000,
        'budgetMax': 720000,
        'durationDays': 30,
        'location': 'Bandra, Mumbai',
        'site': {'name': 'Metro Line 3', 'city': 'Mumbai', 'state': 'Maharashtra'},
        'roles': [
          {'trade': 'Electrician', 'workersRequired': 10, 'wagePerDay': 1000},
        ],
        'applicationCount': 2,
        'createdAt': DateTime.now().subtract(const Duration(days: 8)).toIso8601String(),
      },
    ];

    // Tender Applications
    tenderApplications = {
      't1': [
        {
          'id': 'ta1',
          'tenderId': 't1',
          'subcontractor': {'name': 'Rajesh Labour Co.', 'city': 'Mumbai'},
          'contactPerson': 'Manoj Yadav',
          'contactPhone': '+91 98200 51101',
          'quotedAmount': 1720000,
          'proposedDurationDays': 42,
          'workersAvailable': 28,
          'coverNote': '12 years experience in high-rise masonry & RCC finishes.',
          'status': 'shortlisted',
          'appliedAt': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
          'reviewRemarks': '',
        },
        {
          'id': 'ta2',
          'tenderId': 't1',
          'subcontractor': {'name': 'Sharma Infra', 'city': 'Thane'},
          'contactPerson': 'Anil Jha',
          'contactPhone': '+91 98200 51102',
          'quotedAmount': 1810000,
          'proposedDurationDays': 45,
          'workersAvailable': 24,
          'coverNote': 'Dedicated masonry & curing crew ready immediately.',
          'status': 'pending',
          'appliedAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
          'reviewRemarks': '',
        },
      ],
      't2': [
        {
          'id': 'ta3',
          'tenderId': 't2',
          'subcontractor': {'name': 'Sharma Electricals', 'city': 'Mumbai'},
          'contactPerson': 'Sanjay Mehta',
          'contactPhone': '+91 98200 53301',
          'quotedAmount': 695000,
          'proposedDurationDays': 28,
          'workersAvailable': 12,
          'coverNote': 'Licensed A-grade electrical contractor.',
          'status': 'pending',
          'appliedAt': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
          'reviewRemarks': '',
        },
      ],
    };

    // Post Comments
    postComments = {
      'p1': [
        {
          'id': 'cm1',
          'postId': 'p1',
          'author': {'id': '1', 'fullName': 'Alex Rivera'},
          'text': 'Congratulations to the entire team!',
          'createdAt': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
        },
      ],
    };

    // Conversations
    conversations = [
      {
        'id': '1',
        'name': 'John Construction',
        'lastMessage': 'Hello, can we discuss the project details?',
        'lastMessageTime': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        'unreadCount': 3,
      },
      {
        'id': '2',
        'name': 'ABC Builders',
        'lastMessage': 'The materials have arrived on site.',
        'lastMessageTime': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'unreadCount': 0,
      },
    ];

    // Conversation Messages
    conversationMessages = {
      '1': [
        {
          'id': 'm1',
          'conversationId': '1',
          'sender': 'them',
          'text': 'Hello, can we discuss the project details?',
          'createdAt': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        },
        {
          'id': 'm2',
          'conversationId': '1',
          'sender': 'me',
          'text': 'Sure! Let us review the BOQ and timeline.',
          'createdAt': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
        },
      ],
      '2': [
        {
          'id': 'm3',
          'conversationId': '2',
          'sender': 'them',
          'text': 'The materials have arrived on site.',
          'createdAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        },
      ],
    };
  }

  // ===================== TENDERS =====================
  late List<Map<String, dynamic>> tenders;
  late Map<String, List<Map<String, dynamic>>> tenderApplications;

  // ===================== POST COMMENTS =====================
  late Map<String, List<Map<String, dynamic>>> postComments;

  // ===================== CONVERSATIONS =====================
  late List<Map<String, dynamic>> conversations;
  late Map<String, List<Map<String, dynamic>>> conversationMessages;

  Map<String, Map<String, Map<String, dynamic>>> _seedAttendance(
    List<Map<String, dynamic>> workers,
  ) {
    final now = DateTime.now();
    final y = now.year;
    final m = now.month;
    final maxDay = now.day;
    final result = <String, Map<String, Map<String, dynamic>>>{};

    for (var wi = 0; wi < workers.length; wi++) {
      final w = workers[wi];
      final wid = w['id'].toString();
      final monthly = (w['monthly'] as Map?) ?? {};
      final present = (monthly['present'] as num?)?.toInt() ?? 20;
      final half = (monthly['half'] as num?)?.toInt() ?? 1;
      final absent = (monthly['absent'] as num?)?.toInt() ?? 1;
      var otBudget = (monthly['otHours'] as num?)?.toInt() ?? 0;

      final pattern = <String>[
        ...List.filled(present, 'full'),
        ...List.filled(half, 'half'),
        ...List.filled(absent, 'absent'),
      ];
      if (pattern.isEmpty) pattern.add('full');

      for (var day = 1; day <= maxDay; day++) {
        final status = pattern[(day + wi * 3) % pattern.length];
        var ot = 0;
        if (status != 'absent' && otBudget > 0) {
          ot = day % 4 == 0 ? (otBudget >= 2 ? 2 : 1) : 1;
          if (ot > otBudget) ot = otBudget;
          otBudget -= ot;
        }

        final dayKey = 'd$day';
        result.putIfAbsent(wid, () => {});
        result[wid]![dayKey] = {
          'workerId': wid,
          'status': status,
          'otHours': ot,
          'date': DateTime(y, m, day).toIso8601String(),
        };
      }
    }
    return result;
  }
}