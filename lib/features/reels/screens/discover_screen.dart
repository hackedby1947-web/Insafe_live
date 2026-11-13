import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../api/reel_api.dart';
import '../bloc/reel_bloc.dart';
import '../../../core/di/injection.dart';
import '../../newsfeed/newsfeed_screen.dart';
import '../../newsfeed/widgets/discover_header.dart';
import '../../newsfeed/widgets/discover_widgets.dart';
import 'reels_screen.dart';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Opened with context.push('/discover') (Home bottom nav, live room), so a
    // back button is shown whenever there is something to pop back to.
    final canPop = context.canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: DvColors.bgTop,
          body: DiscoverBackground(
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: DiscoverHeader(showBack: canPop),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: DiscoverSegmentTabs(),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: TabBarView(children: [
                      const NewsfeedScreen(embedded: true),
                      BlocProvider(
                        create: (_) => ReelBloc(api: ReelApi(client: getIt())),
                        child: const ReelsScreen(),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
