import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/express/express_page.dart';
import 'package:streak/core/minimal/minimal_kit.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/widgets/app_confirm_dialog.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/todos/state/todos_controller.dart';

class TodoRecyclePage extends StatelessWidget {
  const TodoRecyclePage({super.key});
  @override
  Widget build(BuildContext context) {
    final controller=context.watch<TodosController>();
    final settings=context.watch<SettingsController>();
    String tr(String pt,String en)=>Localizations.localeOf(context).languageCode=='pt'?pt:en;
    final title=tr('Lixeira','Trash');
    final entries=controller.trash;
    final children=<Widget>[
      if(entries.isEmpty) Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(tr('Lixeira vazia','Trash is empty')))),
      for(final row in entries) Card(child:Column(children:[
        ListTile(leading:const Icon(LucideIcons.archive),title:Text(row.first.text),
          subtitle:row.length>1?Text('${row.length} '+tr('registros','records')):null),
        Wrap(children:[
          TextButton.icon(onPressed:()=>controller.restoreTrash(row.first.id),icon:const Icon(LucideIcons.rotateCcw),label:Text(context.l10n.restore)),
          TextButton.icon(onPressed:()async{
            final yes=await showAppConfirmDialog(context,title:tr('Excluir definitivamente?','Delete permanently?'),message:tr('Essa ação não pode ser desfeita.','This action cannot be undone.'),confirmLabel:context.l10n.delete);
            if(yes==true)await controller.purgeTrash(row.first.id);
          },icon:const Icon(LucideIcons.trash2),label:Text(context.l10n.delete)),
        ])
      ])),
    ];
    if(settings.isExpressStyle)return ExpressScaffold(title:title,children:children);
    return Scaffold(appBar:AppBar(title:settings.isMinimalStyle?null:Text(title)),
      body:ListView(padding:context.pagePadding(16,8,16,32),children:[if(settings.isMinimalStyle)MinimalTitle(title:title),...children]));
  }
}
