import '../models/audit.dart';
import '../models/chat_message.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/note.dart';
import '../models/project.dart';
import '../models/store.dart';
import '../models/task.dart';

abstract final class MockData {
  static const userName = 'Alex Martin';
  static const userEmail = 'alex@shopifyfreelancer.io';

  static double get monthlyRevenue => 12450;
  static int get activeClients => 8;
  static int get activeProjects => 5;
  static int get todayTasks => 7;

  static final clients = [
    Client(
      id: '1',
      name: 'Maison Lumière',
      email: 'contact@maisonlumiere.fr',
      storeName: 'maison-lumiere.myshopify.com',
      status: ClientStatus.active,
      contractValue: 4500,
      lastActivity: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    Client(
      id: '2',
      name: 'Urban Threads Co',
      email: 'hello@urbanthreads.com',
      storeName: 'urban-threads.myshopify.com',
      status: ClientStatus.active,
      contractValue: 3200,
      lastActivity: DateTime.now().subtract(const Duration(days: 1)),
    ),
    Client(
      id: '3',
      name: 'GreenLeaf Organics',
      email: 'team@greenleaf.io',
      storeName: 'greenleaf-organics.myshopify.com',
      status: ClientStatus.prospect,
      contractValue: 2800,
      lastActivity: DateTime.now().subtract(const Duration(days: 3)),
    ),
    Client(
      id: '4',
      name: 'Peak Performance Gear',
      email: 'ops@peakgear.com',
      storeName: 'peak-gear.myshopify.com',
      status: ClientStatus.active,
      contractValue: 5200,
      lastActivity: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    Client(
      id: '5',
      name: 'Artisan Coffee Lab',
      email: 'brew@artisancoffee.com',
      storeName: 'artisan-coffee.myshopify.com',
      status: ClientStatus.paused,
      contractValue: 1800,
      lastActivity: DateTime.now().subtract(const Duration(days: 14)),
    ),
    Client(
      id: '6',
      name: 'Nova Beauty',
      email: 'studio@novabeauty.com',
      storeName: 'nova-beauty.myshopify.com',
      status: ClientStatus.active,
      contractValue: 3900,
      lastActivity: DateTime.now().subtract(const Duration(hours: 8)),
    ),
  ];

  static final stores = [
    ShopifyStore(
      id: '1',
      name: 'Maison Lumière',
      url: 'maison-lumiere.myshopify.com',
      traffic: 45200,
      performanceScore: 87,
      seoScore: 72,
      speedScore: 91,
      clientId: '1',
    ),
    ShopifyStore(
      id: '2',
      name: 'Urban Threads',
      url: 'urban-threads.myshopify.com',
      traffic: 128400,
      performanceScore: 79,
      seoScore: 68,
      speedScore: 84,
      clientId: '2',
    ),
    ShopifyStore(
      id: '3',
      name: 'Peak Performance Gear',
      url: 'peak-gear.myshopify.com',
      traffic: 89300,
      performanceScore: 92,
      seoScore: 81,
      speedScore: 88,
      clientId: '4',
    ),
    ShopifyStore(
      id: '4',
      name: 'Nova Beauty',
      url: 'nova-beauty.myshopify.com',
      traffic: 67800,
      performanceScore: 85,
      seoScore: 74,
      speedScore: 86,
      clientId: '6',
    ),
  ];

  static final projects = [
    Project(
      id: '1',
      title: 'Homepage redesign',
      clientName: 'Maison Lumière',
      status: ProjectStatus.inProgress,
      dueDate: DateTime.now().add(const Duration(days: 12)),
      priority: ProjectPriority.high,
    ),
    Project(
      id: '2',
      title: 'SEO optimization Q2',
      clientName: 'Urban Threads Co',
      status: ProjectStatus.review,
      dueDate: DateTime.now().add(const Duration(days: 5)),
      priority: ProjectPriority.urgent,
    ),
    Project(
      id: '3',
      title: 'Checkout flow audit',
      clientName: 'Peak Performance Gear',
      status: ProjectStatus.backlog,
      dueDate: DateTime.now().add(const Duration(days: 20)),
      priority: ProjectPriority.medium,
    ),
    Project(
      id: '4',
      title: 'Product page templates',
      clientName: 'Nova Beauty',
      status: ProjectStatus.inProgress,
      dueDate: DateTime.now().add(const Duration(days: 8)),
      priority: ProjectPriority.high,
    ),
    Project(
      id: '5',
      title: 'Speed optimization',
      clientName: 'GreenLeaf Organics',
      status: ProjectStatus.backlog,
      dueDate: null,
      priority: ProjectPriority.low,
    ),
    Project(
      id: '6',
      title: 'Theme migration',
      clientName: 'Artisan Coffee Lab',
      status: ProjectStatus.completed,
      dueDate: DateTime.now().subtract(const Duration(days: 3)),
      priority: ProjectPriority.medium,
    ),
  ];

  static final tasks = [
    TaskItem(
      id: '1',
      title: 'Review homepage hero section',
      projectId: '1',
      priority: TaskPriority.high,
      deadline: DateTime.now(),
      tags: ['design', 'homepage'],
      assignee: 'Alex',
      completed: false,
    ),
    TaskItem(
      id: '2',
      title: 'Update meta descriptions for top 20 products',
      projectId: '2',
      priority: TaskPriority.urgent,
      deadline: DateTime.now().add(const Duration(days: 1)),
      tags: ['seo'],
      assignee: 'Alex',
      completed: false,
    ),
    TaskItem(
      id: '3',
      title: 'Run Lighthouse audit on checkout',
      projectId: '3',
      priority: TaskPriority.medium,
      deadline: DateTime.now().add(const Duration(days: 3)),
      tags: ['audit', 'performance'],
      assignee: null,
      completed: false,
    ),
    TaskItem(
      id: '4',
      title: 'Send client progress report',
      projectId: '4',
      priority: TaskPriority.high,
      deadline: DateTime.now(),
      tags: ['client'],
      assignee: 'Alex',
      completed: false,
    ),
    TaskItem(
      id: '5',
      title: 'Configure Google Search Console',
      projectId: '2',
      priority: TaskPriority.low,
      deadline: DateTime.now().add(const Duration(days: 7)),
      tags: ['seo', 'setup'],
      assignee: null,
      completed: true,
    ),
    TaskItem(
      id: '6',
      title: 'Prepare invoice for Maison Lumière',
      projectId: '1',
      priority: TaskPriority.medium,
      deadline: DateTime.now().add(const Duration(days: 2)),
      tags: ['billing'],
      assignee: 'Alex',
      completed: false,
    ),
  ];

  static final audits = [
    ShopifyAudit(
      id: '1',
      storeName: 'Urban Threads',
      overallScore: 74,
      seoScore: 68,
      speedScore: 82,
      uxScore: 71,
      conversionScore: 75,
      createdAt: DateTime.now().subtract(const Duration(hours: 4)),
      recommendations: [
        const AuditRecommendation(
          title: 'Optimize product images',
          description: 'Convert hero images to WebP format. Estimated 1.2s LCP improvement.',
          priority: AuditPriority.critical,
          category: 'Performance',
        ),
        const AuditRecommendation(
          title: 'Add structured data for products',
          description: 'Implement JSON-LD Product schema on all PDPs.',
          priority: AuditPriority.high,
          category: 'SEO',
        ),
        const AuditRecommendation(
          title: 'Simplify checkout steps',
          description: 'Reduce form fields from 8 to 5. A/B test shows +12% conversion potential.',
          priority: AuditPriority.high,
          category: 'Conversion',
        ),
      ],
    ),
    ShopifyAudit(
      id: '2',
      storeName: 'Maison Lumière',
      overallScore: 88,
      seoScore: 82,
      speedScore: 94,
      uxScore: 86,
      conversionScore: 89,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      recommendations: [
        const AuditRecommendation(
          title: 'Improve internal linking',
          description: 'Add related products section with semantic anchor text.',
          priority: AuditPriority.medium,
          category: 'SEO',
        ),
      ],
    ),
  ];

  static final invoices = [
    Invoice(
      id: 'INV-2024-042',
      clientName: 'Maison Lumière',
      amount: 2250,
      status: InvoiceStatus.paid,
      dueDate: DateTime.now().subtract(const Duration(days: 15)),
      issuedAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    Invoice(
      id: 'INV-2024-043',
      clientName: 'Urban Threads Co',
      amount: 1600,
      status: InvoiceStatus.sent,
      dueDate: DateTime.now().add(const Duration(days: 10)),
      issuedAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    Invoice(
      id: 'INV-2024-044',
      clientName: 'Peak Performance Gear',
      amount: 2600,
      status: InvoiceStatus.paid,
      dueDate: DateTime.now().subtract(const Duration(days: 5)),
      issuedAt: DateTime.now().subtract(const Duration(days: 20)),
    ),
    Invoice(
      id: 'INV-2024-045',
      clientName: 'Nova Beauty',
      amount: 1950,
      status: InvoiceStatus.overdue,
      dueDate: DateTime.now().subtract(const Duration(days: 3)),
      issuedAt: DateTime.now().subtract(const Duration(days: 18)),
    ),
    Invoice(
      id: 'INV-2024-046',
      clientName: 'GreenLeaf Organics',
      amount: 1400,
      status: InvoiceStatus.draft,
      dueDate: DateTime.now().add(const Duration(days: 30)),
      issuedAt: DateTime.now(),
    ),
  ];

  static final notes = [
    Note(
      id: '1',
      title: 'Urban Threads — Q2 Strategy',
      content: '''## Goals
- Increase organic traffic by 25%
- Improve PDP conversion rate

## Key actions
1. SEO audit completed ✓
2. A/B test new product gallery
3. Implement reviews widget''',
      updatedAt: DateTime.now().subtract(const Duration(hours: 6)),
      tags: ['strategy', 'seo'],
    ),
    Note(
      id: '2',
      title: 'Client onboarding checklist',
      content: '''- [ ] Shopify admin access
- [ ] Google Analytics 4
- [ ] Search Console
- [ ] Brand assets folder
- [ ] Kickoff call scheduled''',
      updatedAt: DateTime.now().subtract(const Duration(days: 2)),
      tags: ['template'],
    ),
    Note(
      id: '3',
      title: 'Peak Gear — Conversion insights',
      content: 'Mobile checkout abandonment at 68%. Primary drop-off: shipping calculator step.',
      updatedAt: DateTime.now().subtract(const Duration(days: 5)),
      tags: ['audit', 'conversion'],
    ),
  ];

  static final aiSuggestions = [
    'Audit this store',
    'Improve product page',
    'Generate SEO description',
    'Analyze conversion funnel',
    'Generate client report',
  ];

  static final conversations = [
    ChatConversation(
      id: '1',
      title: 'Urban Threads SEO audit',
      updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
      messages: [
        ChatMessage(
          id: '1',
          content: 'Can you audit the SEO for urban-threads.myshopify.com?',
          isUser: true,
          timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        ),
        ChatMessage(
          id: '2',
          content: '''I've analyzed Urban Threads. Here are the key findings:

**SEO Score: 68/100**

Critical issues:
- Missing alt text on 34% of product images
- Duplicate meta descriptions on collection pages
- No blog content strategy

Recommended actions:
1. Implement unique meta descriptions per collection
2. Add FAQ schema to top 10 PDPs
3. Create 2 pillar content pieces monthly''',
          isUser: false,
          timestamp: DateTime.now().subtract(const Duration(hours: 2, minutes: 55)),
        ),
      ],
    ),
    ChatConversation(
      id: '2',
      title: 'Product page optimization',
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      messages: [
        ChatMessage(
          id: '1',
          content: 'How can I improve the product page conversion for a fashion store?',
          isUser: true,
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
        ),
        ChatMessage(
          id: '2',
          content: 'Focus on social proof placement, size guide visibility, and sticky add-to-cart on mobile.',
          isUser: false,
          timestamp: DateTime.now().subtract(const Duration(days: 1, minutes: -2)),
        ),
      ],
    ),
  ];
}
