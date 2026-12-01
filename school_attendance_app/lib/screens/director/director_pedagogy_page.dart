import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import 'director_classes_screen.dart';
import 'director_subjects_screen.dart';

class DirectorPedagogyPage extends StatefulWidget {
  final int initialTabIndex;
  const DirectorPedagogyPage({super.key, this.initialTabIndex = 0});

  @override
  State<DirectorPedagogyPage> createState() => _DirectorPedagogyPageState();
}

class _DirectorPedagogyPageState extends State<DirectorPedagogyPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        context.read<DirectorProvider>().setNavIndex(2, subTab: _tabController.index);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final subTab = context.watch<DirectorProvider>().pedagogySubTabIndex;
    if (_tabController.index != subTab && subTab >= 0 && subTab < 2) {
      _tabController.animateTo(subTab);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion Pédagogique'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppConstants.secondaryColor,
              unselectedLabelColor: AppConstants.textSecondary,
              indicatorColor: AppConstants.secondaryColor,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(icon: Icon(Icons.class_outlined, size: 20), text: 'Classes'),
                Tab(icon: Icon(Icons.book_outlined, size: 20), text: 'Matières'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          DirectorClassesScreen(embedded: true),
          DirectorSubjectsScreen(embedded: true),
        ],
      ),
    );
  }
}
