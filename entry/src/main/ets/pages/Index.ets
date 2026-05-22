import { common, wantAgent, WantAgent } from '@kit.AbilityKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';
import { NotificationCommonDefModule, NotificationModuleShowcase } from '../model/NotificationModule';

const BUNDLE_NAME: string = 'com.hmosdemos.richnotificationwatch';
const ACTION_REPLY: string = 'com.hmosdemos.richnotificationwatch.action.REPLY';
const ACTION_DISMISS: string = 'com.hmosdemos.richnotificationwatch.action.DISMISS';
const ACTION_SNOOZE: string = 'com.hmosdemos.richnotificationwatch.action.SNOOZE';
const QUICK_REPLY_INPUT: string = 'quick_reply_text';
const TEMPLATE_NAME: string = 'downloadTemplate';
const SNOOZE_DELAY_MS: number = 10000;

class HubMessage {
  id: number;
  sender: string;
  channel: string;
  preview: string;
  groupName: string;
  priority: number;
  status: string;
  snoozedUntil: string;

  constructor(id: number, sender: string, channel: string, preview: string, groupName: string, priority: number,
    status: string = 'Queued', snoozedUntil: string = '') {
    this.id = id;
    this.sender = sender;
    this.channel = channel;
    this.preview = preview;
    this.groupName = groupName;
    this.priority = priority;
    this.status = status;
    this.snoozedUntil = snoozedUntil;
  }
}

@Entry
@Component
struct Index {
  @State filterIndex: number = 0;
  @State permissionState: string = 'Unchecked';
  @State templateState: string = 'Not tested';
  @State latestAction: string = 'No action yet';
  @State notificationCount: number = 0;
  @State sentCount: number = 0;
  @State flagSummary: string = 'Flags pending';
  @State groupSummary: string = 'No active groups';
  @State messages: HubMessage[] = [
    new HubMessage(101, 'Mina', 'Family', 'Can you review the travel plan?', 'personal', 3),
    new HubMessage(102, 'Ops Desk', 'Work', 'Server patch window moved to 18:30.', 'work', 2),
    new HubMessage(103, 'Calendar', 'Focus', 'Design review starts in fifteen minutes.', 'work', 1),
    new HubMessage(104, 'News Bot', 'Muted', 'Daily wearable digest is ready.', 'digest', 0)
  ];

  private subscriber?: commonEventManager.CommonEventSubscriber;
  private readonly bundleOption:NotificationCommonDefModule=NotificationModuleShowcase.createBundleOption(BUNDLE_NAME);

  aboutToAppear(): void {
    this.bootstrap();
  }

  aboutToDisappear(): void {
    if (this.subscriber) {
      commonEventManager.unsubscribe(this.subscriber);
      this.subscriber = undefined;
    }
  }

  async bootstrap(): Promise<void> {
    await this.subscribeActionEvents();
    await this.ensureSlots();
    await this.refreshActiveStats();
  }

  async subscribeActionEvents(): Promise<void> {
    if (this.subscriber) {
      return;
    }

    try {
      const subscriber = await commonEventManager.createSubscriber({
        events: [ACTION_REPLY, ACTION_DISMISS, ACTION_SNOOZE]
      });
      commonEventManager.subscribe(subscriber, (err: BusinessError, data: commonEventManager.CommonEventData) => {
        if (err) {
          this.latestAction = `Action event failed: ${err.code}`;
          return;
        }
        this.handleActionEvent(data);
      });
      this.subscriber = subscriber;
      this.latestAction = 'Action bridge ready';
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Action bridge failed');
    }
  }

  async requestPermission(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;

    try {
      const enabled = await notificationManager.isNotificationEnabled();
      if (!enabled) {
        await notificationManager.requestEnableNotification(context);
      }
      const refreshed = await notificationManager.isNotificationEnabled();
      this.permissionState = refreshed ? 'Allowed' : 'Off';
    } catch (error) {
      const err = error as BusinessError;
      this.permissionState = err.code === 1600004 ? 'Denied' : `Error ${err.code}`;
    }
  }

  async ensureSlots(): Promise<void> {
    try {
      await notificationManager.addSlot(notificationManager.SlotType.SOCIAL_COMMUNICATION);
      await notificationManager.addSlot(notificationManager.SlotType.SERVICE_INFORMATION);
      await notificationManager.addSlot(notificationManager.SlotType.CONTENT_INFORMATION);
      this.latestAction = 'Notification slots ready';
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Slot setup failed');
    }
  }

  async publishRichMessage(messageId: number, actionMode: number): Promise<void> {
    await this.requestPermission();
    const message = this.findMessage(messageId);
    if (!message) {
      return;
    }

    try {
      const openAgent = await this.createOpenAgent(message);
      const actionButtons = await this.createActionButtons(message, actionMode);
      const request: notificationManager.NotificationRequest = {
        id: message.id,
        label: `msg-${message.id}`,
        appMessageId: `rich-watch-${message.id}-${this.sentCount + 1}`,
        notificationSlotType: this.slotForPriority(message.priority),
        groupName: message.groupName,
        badgeNumber: this.messages.length,
        showDeliveryTime: true,
        tapDismissed: false,
        isAlertOnce: message.priority < 3,
        color: this.colorForPriority(message.priority),
        colorEnabled: true,
        wantAgent: openAgent,
        actionButtons: actionButtons,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_MULTILINE,
          multiLine: {
            title: `${message.sender} - ${this.priorityLabel(message.priority)}`,
            text: message.preview,
            additionalText: message.channel,
            briefText: `${message.channel}: ${message.preview}`,
            longTitle: `${message.channel} grouped messages`,
            lines: this.groupLines(message.groupName)
          }
        }
      };

      await notificationManager.publish(request);
      this.sentCount += 1;
      this.updateMessageStatus(message.id, actionMode === 0 ? 'Reply ready' : 'Snooze ready');
      this.latestAction = `Published ${message.sender}`;
      await this.refreshActiveStats();
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Publish failed');
    }
  }

  async publishTemplateDigest(): Promise<void> {
    await this.requestPermission();

    try {
      const supported = await notificationManager.isSupportTemplate(TEMPLATE_NAME);
      this.templateState = supported ? 'Supported' : 'Fallback';
      const digestAgent = await this.createActionAgent(ACTION_DISMISS, 9100, 900);
      const request: notificationManager.NotificationRequest = {
        id: 900,
        label: 'digest-template',
        appMessageId: `rich-watch-template-${this.sentCount + 1}`,
        notificationSlotType: notificationManager.SlotType.SERVICE_INFORMATION,
        groupName: 'digest',
        showDeliveryTime: true,
        tapDismissed: true,
        wantAgent: await this.createOpenAgent(this.messages[0]),
        actionButtons: [
          {
            title: 'Dismiss',
            wantAgent: digestAgent,
            extras: {
              actionName: 'dismiss-template'
            }
          }
        ],
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: 'Notification center digest',
            text: `${this.highPriorityCount()} priority messages grouped`,
            additionalText: this.bundleOption.bundle
          }
        }
      };

      if (supported) {
        request.template=NotificationModuleShowcase.createDigestTemplate(this.messages.length,this.templateProgress());
      }

      await notificationManager.publish(request);
      this.sentCount += 1;
      this.latestAction = supported ? 'Template digest published' : 'Basic digest published';
      await this.refreshActiveStats();
    } catch (error) {
      this.templateState = 'Error';
      this.latestAction = this.errorMessage(error, 'Template failed');
    }
  }

  async clearAllNotifications(): Promise<void> {
    try {
      await notificationManager.cancelAll();
      this.messages = this.messages.map((item: HubMessage) => {
        return new HubMessage(item.id, item.sender, item.channel, item.preview, item.groupName, item.priority,
          'Cleared', item.snoozedUntil);
      });
      this.latestAction = 'Notifications cleared';
      await this.refreshActiveStats();
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Clear failed');
    }
  }

  async refreshActiveStats(): Promise<void> {
    try {
      const active = await notificationManager.getActiveNotifications();
      this.notificationCount = active.length;
      this.groupSummary = this.describeGroups(active);
      this.flagSummary = this.describeFlags(active);
    } catch (error) {
      this.flagSummary = this.errorMessage(error, 'Flags unavailable');
    }
  }

  async createOpenAgent(message: HubMessage): Promise<WantAgent> {
    try {
      return await wantAgent.getWantAgent({
        wants: [
          {
            bundleName: BUNDLE_NAME,
            abilityName: 'EntryAbility',
            parameters: {
              messageId: message.id,
              source: 'notification'
            }
          }
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 1000 + message.id,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Open action failed');
      throw new Error(this.latestAction);
    }
  }

  async createActionButtons(message: HubMessage,
    actionMode: number): Promise<Array<notificationManager.NotificationActionButton>> {
    const dismissAgent = await this.createActionAgent(ACTION_DISMISS, 3000 + message.id, message.id);

    if (actionMode === 0) {
      const replyAgent = await this.createActionAgent(ACTION_REPLY, 2000 + message.id, message.id);
      const quickReplyInput = NotificationModuleShowcase.createQuickReplyInput(QUICK_REPLY_INPUT);
      return [
        NotificationModuleShowcase.createReplyButton('Reply', replyAgent, quickReplyInput,
          this.priorityLabel(message.priority)),
        NotificationModuleShowcase.createActionButton('Dismiss', dismissAgent, 'dismiss')
      ];
    }

    const snoozeAgent = await this.createActionAgent(ACTION_SNOOZE, 4000 + message.id, message.id);
    return [
      NotificationModuleShowcase.createActionButton('Snooze', snoozeAgent, 'snooze'),
      NotificationModuleShowcase.createActionButton('Dismiss', dismissAgent, 'dismiss')
    ];
  }

  async createActionAgent(action: string, requestCode: number, messageId: number): Promise<WantAgent> {
    try {
      return await wantAgent.getWantAgent({
        wants: [
          {
            action: action,
            parameters: {
              messageId: messageId,
              source: 'notification-action'
            }
          }
        ],
        actionType: wantAgent.OperationType.SEND_COMMON_EVENT,
        requestCode: requestCode,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
    } catch (error) {
      this.latestAction = this.errorMessage(error, 'Notification action failed');
      throw new Error(this.latestAction);
    }
  }

  handleActionEvent(data: commonEventManager.CommonEventData): void {
    const messageId = this.messageIdFrom(data.parameters);

    if (data.event === ACTION_REPLY) {
      const reply = this.replyFrom(data.parameters);
      this.updateMessageStatus(messageId, `Replied: ${reply}`);
      this.latestAction = `Reply captured for ${messageId}`;
      this.refreshActiveStats();
      return;
    }

    if (data.event === ACTION_DISMISS) {
      try {
        notificationManager.cancel(messageId);
      } catch (error) {
        this.latestAction = this.errorMessage(error, 'Cancel failed');
      }
      this.updateMessageStatus(messageId, 'Dismissed');
      this.latestAction = `Dismissed ${messageId}`;
      this.refreshActiveStats();
      return;
    }

    if (data.event === ACTION_SNOOZE) {
      const snoozedUntil = this.timeLabel(SNOOZE_DELAY_MS);
      this.updateMessageStatus(messageId, 'Snoozed', snoozedUntil);
      this.latestAction = `Snoozed ${messageId}`;
      setTimeout(() => {
        this.publishRichMessage(messageId, 0);
      }, SNOOZE_DELAY_MS);
    }
  }

  findMessage(messageId: number): HubMessage | undefined {
    return this.messages.find((item: HubMessage) => item.id === messageId);
  }

  updateMessageStatus(messageId: number, status: string, snoozedUntil: string = ''): void {
    this.messages = this.messages.map((item: HubMessage) => {
      if (item.id !== messageId) {
        return item;
      }
      return new HubMessage(item.id, item.sender, item.channel, item.preview, item.groupName, item.priority, status,
        snoozedUntil);
    });
  }

  filteredMessages(): HubMessage[] {
    if (this.filterIndex === 1) {
      return this.messages.filter((item: HubMessage) => item.priority >= 2);
    }
    if (this.filterIndex === 2) {
      return this.messages.filter((item: HubMessage) => item.priority <= 1);
    }
    return this.messages;
  }

  groupLines(groupName: string): Array<string> {
    return this.messages
      .filter((item: HubMessage) => item.groupName === groupName)
      .map((item: HubMessage) => `${this.priorityLabel(item.priority)} ${item.sender}: ${item.preview}`);
  }

  slotForPriority(priority: number): notificationManager.SlotType {
    if (priority >= 2) {
      return notificationManager.SlotType.SOCIAL_COMMUNICATION;
    }
    if (priority === 1) {
      return notificationManager.SlotType.SERVICE_INFORMATION;
    }
    return notificationManager.SlotType.CONTENT_INFORMATION;
  }

  highPriorityCount(): number {
    return this.messages.filter((item: HubMessage) => item.priority >= 2).length;
  }

  templateProgress(): number {
    return Math.min(100, 25 + this.highPriorityCount() * 25);
  }

  messageIdFrom(parameters?: Record<string, Object>): number {
    if (!parameters) {
      return 0;
    }
    const raw = parameters.messageId;
    const parsed = Number(raw);
    return isNaN(parsed) ? 0 : parsed;
  }

  replyFrom(parameters?: Record<string, Object>): string {
    if (!parameters) {
      return 'quick reply';
    }

    const candidates: string[] = [
      QUICK_REPLY_INPUT,
      'reply',
      'replyText',
      'input',
      'text'
    ];
    for (let index = 0; index < candidates.length; index++) {
      const value = parameters[candidates[index]];
      if (typeof value === 'string' && value.length > 0) {
        return value;
      }
    }
    return 'quick reply';
  }

  describeGroups(active: Array<notificationManager.NotificationRequest>): string {
    const groups: string[] = [];
    active.forEach((request: notificationManager.NotificationRequest) => {
      const group = request.groupName ? request.groupName : 'default';
      if (groups.indexOf(group) < 0) {
        groups.push(group);
      }
    });
    return groups.length === 0 ? 'No active groups' : groups.join(', ');
  }

  describeFlags(active: Array<notificationManager.NotificationRequest>): string {
    for (let index = 0; index < active.length; index++) {
      const summary = NotificationModuleShowcase.summarizeNotificationFlags(active[index]);
      if (summary !== 'Flags pending') {
        return summary;
      }
    }
    return 'Flags pending';
  }

  priorityLabel(priority: number): string {
    if (priority >= 3) {
      return 'Critical';
    }
    if (priority === 2) {
      return 'High';
    }
    if (priority === 1) {
      return 'Normal';
    }
    return 'Muted';
  }

  priorityColor(priority: number): ResourceColor {
    if (priority >= 3) {
      return '#EF4444';
    }
    if (priority === 2) {
      return '#F97316';
    }
    if (priority === 1) {
      return '#38BDF8';
    }
    return '#64748B';
  }

  colorForPriority(priority: number): number {
    if (priority >= 3) {
      return 0xEF4444;
    }
    if (priority === 2) {
      return 0xF97316;
    }
    if (priority === 1) {
      return 0x38BDF8;
    }
    return 0x64748B;
  }

  statusText(value: string, maxLength: number = 42): string {
    if (value.length <= maxLength) {
      return value;
    }
    return `${value.substring(0, maxLength - 1)}...`;
  }

  timeLabel(delayMs: number): string {
    const date = new Date(new Date().getTime() + delayMs);
    const minutes = date.getMinutes() < 10 ? `0${date.getMinutes()}` : `${date.getMinutes()}`;
    return `${date.getHours()}:${minutes}`;
  }

  errorMessage(error: Object, fallback: string): string {
    const err = error as BusinessError;
    if (err && err.code) {
      return `${fallback}: ${err.code}`;
    }
    return fallback;
  }

  @Builder
  FilterChip(label: string, index: number): void {
    Text(label)
      .fontSize(8)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.filterIndex === index ? '#111827' : '#CBD5E1')
      .height(20)
      .padding({ left: 7, right: 7 })
      .backgroundColor(this.filterIndex === index ? '#E5E7EB' : '#1F2937')
      .borderRadius(10)
      .textAlign(TextAlign.Center)
      .onClick(() => {
        this.filterIndex = index;
      })
  }

  @Builder
  StatCell(label: string, value: string): void {
    Column({ space: 2 }) {
      Text(label)
        .fontSize(7)
        .fontColor('#94A3B8')
        .maxLines(1)
      Text(value)
        .fontSize(8)
        .fontWeight(FontWeight.Medium)
        .fontColor('#F8FAFC')
        .maxLines(1)
    }
    .layoutWeight(1)
    .height(34)
    .padding({ left: 7, right: 7, top: 4, bottom: 4 })
    .backgroundColor('#18212F')
    .borderRadius(8)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  MessageCard(message: HubMessage): void {
    Column({ space: 5 }) {
      Row() {
        Column({ space: 2 }) {
          Text(message.sender)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F8FAFC')
            .maxLines(1)
          Text(message.channel)
            .fontSize(8)
            .fontColor('#94A3B8')
            .maxLines(1)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text(this.priorityLabel(message.priority))
          .fontSize(8)
          .fontColor('#111827')
          .height(20)
          .padding({ left: 6, right: 6 })
          .backgroundColor(this.priorityColor(message.priority))
          .borderRadius(10)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      Text(message.preview)
        .fontSize(9)
        .fontColor('#E2E8F0')
        .maxLines(1)

      Row({ space: 6 }) {
        Button('Reply')
          .height(24)
          .layoutWeight(1)
          .fontSize(9)
          .onClick(() => {
            this.publishRichMessage(message.id, 0);
          })
        Button('Snooze')
          .height(24)
          .layoutWeight(1)
          .fontSize(9)
          .onClick(() => {
            this.publishRichMessage(message.id, 1);
          })
      }
      .width('100%')

      Row() {
        Text(this.statusText(message.status))
          .fontSize(8)
          .fontColor('#A7F3D0')
          .maxLines(1)
          .layoutWeight(1)
        if (message.snoozedUntil.length > 0) {
          Text(message.snoozedUntil)
            .fontSize(8)
            .fontColor('#FDE68A')
            .maxLines(1)
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .backgroundColor('#111827')
    .borderRadius(8)
    .border({ width: 1, color: '#253044' })
  }

  @Builder
  BottomAction(label: string, action: () => void): void {
    Text(label)
      .height(26)
      .layoutWeight(1)
      .fontSize(8)
      .fontWeight(FontWeight.Medium)
      .fontColor('#FFFFFF')
      .maxLines(1)
      .textAlign(TextAlign.Center)
      .backgroundColor('#1F7AFF')
      .borderRadius(13)
      .onClick(action)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column({ space: 5 }) {
        Row() {
          Column({ space: 1 }) {
            Text('Notify Hub')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F8FAFC')
              .maxLines(1)
            Text('HarmonyOS 6.0.1(21)')
              .fontSize(7)
              .fontColor('#94A3B8')
              .maxLines(1)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text(`${this.notificationCount}`)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111827')
            .width(24)
            .height(24)
            .backgroundColor('#22C55E')
            .borderRadius(12)
            .textAlign(TextAlign.Center)
        }
        .width('50%')

        Row({ space: 5 }) {
          this.StatCell('Permission', this.permissionState)
          this.StatCell('Template', this.templateState)
        }
        .width('62%')

        Row({ space: 5 }) {
          this.FilterChip('All', 0)
          this.FilterChip('Priority', 1)
          this.FilterChip('Quiet', 2)
        }
        .width('58%')
        .justifyContent(FlexAlign.Center)

        Scroll() {
          Column({ space: 6 }) {
            ForEach(this.filteredMessages(), (message: HubMessage) => {
              this.MessageCard(message)
            }, (message: HubMessage) => `${message.id}`)

            Column({ space: 4 }) {
              Text(this.statusText(this.latestAction))
                .fontSize(9)
                .fontColor('#F8FAFC')
                .maxLines(2)
              Text(this.statusText(this.flagSummary))
                .fontSize(8)
                .fontColor('#93C5FD')
                .maxLines(1)
              Text(this.statusText(this.groupSummary))
                .fontSize(8)
                .fontColor('#C4B5FD')
                .maxLines(1)
            }
            .width('100%')
            .padding({ left: 8, right: 8, top: 7, bottom: 7 })
            .backgroundColor('#18212F')
            .borderRadius(8)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('78%')

        Row({ space: 5 }) {
          this.BottomAction('Allow', () => {
            this.requestPermission();
          })
          this.BottomAction('Digest', () => {
            this.publishTemplateDigest();
          })
          this.BottomAction('Clear', () => {
            this.clearAllNotifications();
          })
        }
        .width('72%')
      }
      .width('100%')
      .height('100%')
      .padding({ top: 26, bottom: 24 })
      .alignItems(HorizontalAlign.Center)
      .clip(true)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B1020')
  }
}