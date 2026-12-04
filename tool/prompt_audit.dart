import 'package:gadget_publisher/features/generation/domain/image_prompt_builder.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  const builder = ImagePromptBuilder();
  for (final brand in PostBrand.values) {
    final r = builder.buildWithPlan(
      brand: brand,
      format: PostFormat.feed,
      briefing: 'tip of the week',
      creativeBrief: CreativeBrief.defaultsFor(brand).copyWith(
        objective: 'Show a clear tip',
        scene: 'Warm living room, soft daylight, one clear focus',
        hookOnArt: 'Dica do dia',
        supportOnArt: 'Com carinho',
      ),
    );
    final p = r.prompt;
    int count(String s) => RegExp(RegExp.escape(s)).allMatches(p).length;
    print('--- ${brand.label} ---');
    print('chars=${p.length} lines=${p.split('\n').length}');
    print('GOLDEN RULE x${count('GOLDEN RULE')}');
    print('CROSS-POST x${count('CROSS-POST CONSISTENCY')}');
    print('LOGO HARD LOCK x${count('LOGO HARD LOCK')}');
    print('LINO SIZE x${count('LINO SIZE LOCK')}');
    print('AGE LOCK x${count('AGE LOCK')}');
    print('CAREGIVER UNIFORM x${count('CAREGIVER UNIFORM')}');
    print('GAT MASCOT x${count('GAT MASCOT LOCK')}');
    print('mentions Angel=${p.contains('Angel')}');
    print('mentions Gadget=${p.contains('Gadget Apps')}');
    print('mentions Diaria=${p.contains('DiáriaSegura') || p.contains('Diaria')}');
    print('QUALITY If Angel=${p.contains("If Angel's Care")}');
    print('QUALITY If Gadget=${p.contains('If Gadget Apps')}');
    print('QUALITY Diaria bullet=${p.contains('DiáriaSegura:')}');
  }
}
