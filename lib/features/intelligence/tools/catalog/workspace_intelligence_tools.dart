import '../../models/tool_models.dart';
import '../tool_registry.dart';

// Registers Google Workspace, search, maps, travel, code, RAG, media gen, and memory tools.
List<RegisteredTool> buildWorkspaceIntelligenceTools() => [
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'gmail_search_read',
      description:
          'Search Gmail inbox threads and read or summarize email messages. Queries Gmail API with search operators (from:, subject:, is:unread) and fetches thread content.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'max_results': {
            'type': 'integer',
            'description': 'max results (range: 1 to 50) (default: 10)',
          },
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'gmail_search_read', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'gmail_draft_send',
      description:
          'Compose a Gmail draft or send an email to specified recipients. Creates or sends MIME email messages through Gmail API with recipient, subject, and body validation.',
      parameters: {
        'type': 'object',
        'properties': {
          'mode': {
            'type': 'string',
            'description': 'mode (allowed values: draft, send) (default: draft)',
            'enum': ['draft', 'send'],
          },
          'to': {
            'type': 'array',
            'description': 'to',
            'items': {'type': 'string'},
          },
          'subject': {'type': 'string', 'description': 'subject'},
          'body': {'type': 'string', 'description': 'body'},
        },
        'required': ['to', 'subject', 'body'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'gmail_draft_send', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_drive_search',
      description:
          'Search files, folders, PDFs, and Workspace documents in Google Drive. Queries Google Drive API v3 by filename, full-text keywords, or MIME type.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'mime_type': {'type': 'string', 'description': 'mime type'},
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_drive_search',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_docs_manage',
      description:
          'Create new Google Docs, read document text, or append content to an existing Doc. Interacts with Google Docs API with conditional field requirements per action.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, read, append)',
            'enum': ['create', 'read', 'append'],
          },
          'document_id': {'type': 'string', 'description': 'document id'},
          'title': {'type': 'string', 'description': 'title'},
          'content': {'type': 'string', 'description': 'content'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'google_docs_manage', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_sheets_manage',
      description:
          'Create spreadsheets, read A1 ranges, or append rows in Google Sheets. Interacts with Google Sheets API v4 using conditional validation for create, read_range, and append_rows.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: create, read_range, append_rows)',
            'enum': ['create', 'read_range', 'append_rows'],
          },
          'spreadsheet_id': {
            'type': 'string',
            'description': 'spreadsheet id',
          },
          'title': {'type': 'string', 'description': 'title'},
          'range': {'type': 'string', 'description': 'range'},
          'rows': {
            'type': 'array',
            'description': 'rows',
            'items': {
              'type': 'array',
              'items': {'type': 'string'},
            },
          },
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_sheets_manage',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_slides_manage',
      description:
          'Summarize existing Google Slides presentations or create new slide decks. Interacts with Google Slides API v1 to extract slide text or initialize presentations.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: summarize, create)',
            'enum': ['summarize', 'create'],
          },
          'presentation_id': {
            'type': 'string',
            'description': 'presentation id',
          },
          'title': {'type': 'string', 'description': 'title'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_slides_manage',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'calendar_manage_events',
      description:
          'Create, list, update, or delete calendar events and check schedule availability. Manages events across local Android CalendarProvider and synced Google Calendar accounts.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: create, list, update, delete)',
            'enum': ['create', 'list', 'update', 'delete'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'start_iso': {'type': 'string', 'description': 'start iso'},
          'end_iso': {'type': 'string', 'description': 'end iso'},
          'location': {'type': 'string', 'description': 'location'},
          'event_id': {'type': 'string', 'description': 'event id'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'calendar_manage_events',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'notes_keep_manage',
      description:
          'Create, append to, or search text notes and bulleted checklists. Stores notes and shopping lists locally in Kritha SQLite or syncs with Google Keep.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: create_note, create_list, append, search)',
            'enum': ['create_note', 'create_list', 'append', 'search'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'content': {'type': 'string', 'description': 'content'},
          'items': {
            'type': 'array',
            'description': 'items',
            'items': {'type': 'string'},
          },
          'query': {'type': 'string', 'description': 'query'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'notes_keep_manage', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'tasks_manage',
      description:
          'Create, list, complete, or delete to-do tasks and due-date reminders. Manages personal task lists locally or via Google Tasks synchronization.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: create, list, complete, delete)',
            'enum': ['create', 'list', 'complete', 'delete'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'due_iso': {'type': 'string', 'description': 'due iso'},
          'task_id': {'type': 'string', 'description': 'task id'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'tasks_manage', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_chat_meet',
      description:
          'Search Google Chat spaces/messages or list/create Google Meet video links. Connects to Google Workspace Chat and Meet APIs for team messaging and video conferencing.',
      parameters: {
        'type': 'object',
        'properties': {
          'service': {
            'type': 'string',
            'description': 'service (allowed values: chat, meet)',
            'enum': ['chat', 'meet'],
          },
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: search, list_upcoming, create_link)',
            'enum': ['search', 'list_upcoming', 'create_link'],
          },
          'query': {'type': 'string', 'description': 'query'},
        },
        'required': ['service', 'action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'google_chat_meet', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'play_music_media',
      description:
          'Search and play songs, albums, artists, playlists, or radio stations in YouTube Music or the default media app. Dispatches MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH to YouTube Music or installed audio players.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'media_type': {
            'type': 'string',
            'description':
                'media type (allowed values: song, album, artist, playlist, radio) (default: song)',
            'enum': ['song', 'album', 'artist', 'playlist', 'radio'],
          },
          'provider_package': {
            'type': 'string',
            'description': 'provider package',
          },
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'play_music_media', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_home_control',
      description:
          'Control smart home lights, thermostats, switches, locks, cameras, and routines via Google Home. Executes HomeGraph commands across smart devices, rooms, and household automation routines.',
      parameters: {
        'type': 'object',
        'properties': {
          'target_type': {
            'type': 'string',
            'description': 'target type (allowed values: device, room, routine)',
            'enum': ['device', 'room', 'routine'],
          },
          'target_name': {'type': 'string', 'description': 'target name'},
          'command': {'type': 'string', 'description': 'command'},
          'value': {'type': 'string', 'description': 'value'},
        },
        'required': ['target_type', 'target_name', 'command'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_home_control',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_photos_search',
      description:
          'Search personal photo and video libraries by people, dates, locations, or objects. Queries Google Photos Library API with semantic and date-range filters.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'date_from': {
            'type': 'string',
            'description': 'date from (format: date)',
          },
          'date_to': {'type': 'string', 'description': 'date to (format: date)'},
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_photos_search',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_play_store',
      description:
          'Search for Android applications or open an app listing in the Google Play Store. Launches market://search or market://details intents to browse or install Android apps.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'package_name': {'type': 'string', 'description': 'package name'},
        },
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'google_play_store', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'google_workspace_admin_analytics',
      description:
          'Query Google Classroom coursework, Google Ads, Google Analytics, Business Profile, or NotebookLM notebooks. Unified connector for specialized Google Workspace, education, marketing, and notebook services.',
      parameters: {
        'type': 'object',
        'properties': {
          'service': {
            'type': 'string',
            'description':
                'service (allowed values: classroom, ads, analytics, business_profile, notebooklm)',
            'enum': [
              'classroom',
              'ads',
              'analytics',
              'business_profile',
              'notebooklm',
            ],
          },
          'query': {'type': 'string', 'description': 'query'},
        },
        'required': ['service', 'query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'google_workspace_admin_analytics',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'web_search',
      description:
          'Search the live web for current news, weather, sports scores, facts, and real-time grounding. Executes real-time web search queries and returns grounded snippets and source URLs.',
      parameters: {
        'type': 'object',
        'properties': {
          'queries': {
            'type': 'array',
            'description': 'queries',
            'items': {'type': 'string'},
          },
        },
        'required': ['queries'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'web_search', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'maps_search_places',
      description:
          'Find nearby businesses, restaurants, pharmacies, opening hours, ratings, and addresses. Queries Google Maps / local place search for points of interest and venue metadata.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'near_location': {'type': 'string', 'description': 'near location'},
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'maps_search_places', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'maps_navigation_directions',
      description:
          'Start turn-by-turn navigation or compute travel route ETA between origin and destination. Launches Google Maps turn-by-turn navigation intent or calculates driving/walking/transit routes.',
      parameters: {
        'type': 'object',
        'properties': {
          'destination': {'type': 'string', 'description': 'destination'},
          'origin': {'type': 'string', 'description': 'origin'},
          'mode': {
            'type': 'string',
            'description':
                'mode (allowed values: driving, walking, transit, bicycling) (default: driving)',
            'enum': ['driving', 'walking', 'transit', 'bicycling'],
          },
        },
        'required': ['destination'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'maps_navigation_directions',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'youtube_search_summarize',
      description:
          'Search YouTube videos or summarize the transcript and key points of a YouTube video URL. Fetches YouTube video search results or extracts captions to summarize video content.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: search, summarize_url)',
            'enum': ['search', 'summarize_url'],
          },
          'query_or_url': {'type': 'string', 'description': 'query or url'},
        },
        'required': ['action', 'query_or_url'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'youtube_search_summarize',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'travel_flights_search',
      description:
          'Search real-time commercial flight schedules, airlines, stops, and ticket fares. Queries Google Flights schedules using IATA airport codes and travel dates.',
      parameters: {
        'type': 'object',
        'properties': {
          'origin_iata': {'type': 'string', 'description': 'origin iata'},
          'destination_iata': {
            'type': 'string',
            'description': 'destination iata',
          },
          'departure_date': {
            'type': 'string',
            'description': 'departure date (format: date)',
          },
          'return_date': {
            'type': 'string',
            'description': 'return date (format: date)',
          },
          'cabin_class': {
            'type': 'string',
            'description':
                'cabin class (allowed values: economy, premium_economy, business, first) (default: economy)',
            'enum': ['economy', 'premium_economy', 'business', 'first'],
          },
        },
        'required': ['origin_iata', 'destination_iata', 'departure_date'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'travel_flights_search',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'travel_hotels_search',
      description:
          'Search hotel availability, nightly rates, amenities, and guest ratings. Queries Google Hotels accommodation listings for a destination and check-in/out window.',
      parameters: {
        'type': 'object',
        'properties': {
          'location': {'type': 'string', 'description': 'location'},
          'check_in_date': {
            'type': 'string',
            'description': 'check in date (format: date)',
          },
          'check_out_date': {
            'type': 'string',
            'description': 'check out date (format: date)',
          },
          'guests': {
            'type': 'integer',
            'description': 'guests (range: 1 to ) (default: 2)',
          },
        },
        'required': ['location', 'check_in_date', 'check_out_date'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'travel_hotels_search',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'code_execution_sandbox',
      description:
          'Execute isolated Python or JavaScript snippets for exact math, data parsing, and verification. Runs sandboxed code and captures stdout, stderr, and exit status.',
      parameters: {
        'type': 'object',
        'properties': {
          'language': {
            'type': 'string',
            'description': 'language (allowed values: python, javascript)',
            'enum': ['python', 'javascript'],
          },
          'code': {'type': 'string', 'description': 'code'},
        },
        'required': ['language', 'code'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'code_execution_sandbox',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'url_context_reader',
      description:
          'Fetch, extract, and convert clean readable text from a user-provided web URL. Downloads HTML/Markdown content from an HTTP/HTTPS link and strips boilerplate for LLM context.',
      parameters: {
        'type': 'object',
        'properties': {
          'url': {'type': 'string', 'description': 'url (format: uri)'},
        },
        'required': ['url'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'url_context_reader', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'local_file_rag_search',
      description:
          'Perform semantic vector retrieval across attached PDFs, notes, and local documents. Searches embedded document chunks in SQLite to ground answers in user-uploaded files.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
          'file_ids': {
            'type': 'array',
            'description': 'file ids',
            'items': {'type': 'string'},
          },
          'top_k': {
            'type': 'integer',
            'description': 'top k (range: 1 to 20) (default: 5)',
          },
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'local_file_rag_search',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'canvas_artifact_editor',
      description:
          'Create or update standalone editable documents, code files, or interactive HTML previews in a side-by-side canvas. Manages structured multi-file or single-document artifacts outside linear chat bubbles.',
      parameters: {
        'type': 'object',
        'properties': {
          'title': {'type': 'string', 'description': 'title'},
          'artifact_type': {
            'type': 'string',
            'description': 'artifact type (allowed values: markdown, html, code)',
            'enum': ['markdown', 'html', 'code'],
          },
          'content': {'type': 'string', 'description': 'content'},
        },
        'required': ['title', 'artifact_type', 'content'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'canvas_artifact_editor',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'generate_image',
      description:
          'Generate or edit raster images and illustrations from descriptive text prompts. Calls configured image generation backend models (e.g., Imagen / FLUX / OpenRouter) and saves output locally.',
      parameters: {
        'type': 'object',
        'properties': {
          'prompt': {'type': 'string', 'description': 'prompt'},
          'aspect_ratio': {
            'type': 'string',
            'description':
                'aspect ratio (allowed values: 1:1, 16:9, 9:16, 4:3) (default: 1:1)',
            'enum': ['1:1', '16:9', '9:16', '4:3'],
          },
        },
        'required': ['prompt'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'generate_image', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'generate_video',
      description:
          'Synthesize short video clips and motion scenes from text prompts. Calls video generation model providers (e.g., Veo) to render MP4 clips.',
      parameters: {
        'type': 'object',
        'properties': {
          'prompt': {'type': 'string', 'description': 'prompt'},
          'duration_seconds': {
            'type': 'integer',
            'description': 'duration seconds (range: 2 to 30) (default: 5)',
          },
        },
        'required': ['prompt'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'generate_video', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'deep_research',
      description:
          'Conduct multi-step autonomous web research and synthesize a cited Markdown report. Plans sub-queries, reads multiple sources iteratively, and compiles a structured research dossier.',
      parameters: {
        'type': 'object',
        'properties': {
          'research_topic': {'type': 'string', 'description': 'research topic'},
        },
        'required': ['research_topic'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'deep_research', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'scheduled_actions',
      description:
          'Schedule one-time or recurring background assistant prompts and automated briefings. Registers WorkManager / background cron tasks that execute prompts on a defined schedule.',
      parameters: {
        'type': 'object',
        'properties': {
          'prompt': {'type': 'string', 'description': 'prompt'},
          'cron_or_iso': {'type': 'string', 'description': 'cron or iso'},
        },
        'required': ['prompt', 'cron_or_iso'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'scheduled_actions', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'memory_store_recall',
      description:
          'Save, semantically recall, or delete persistent user preferences and facts across conversations. Reads and writes user memory items in local SQLite storage with conditional validation per action.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: save, recall, delete)',
            'enum': ['save', 'recall', 'delete'],
          },
          'fact': {'type': 'string', 'description': 'fact'},
          'query': {'type': 'string', 'description': 'query'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'memory_store_recall',
      ...call.arguments,
    },
  ),
];
