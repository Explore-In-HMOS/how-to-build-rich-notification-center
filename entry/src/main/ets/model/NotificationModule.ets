import { WantAgent } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';

export type NotificationActionButtonModule = notificationManager.NotificationActionButton;
export type NotificationCommonDefModule = notificationManager.BundleOption;
export interface NotificationFlagsModule {
  readonly soundEnabled?: number;
  readonly vibrationEnabled?: number;
}
export type NotificationTemplateModule = notificationManager.NotificationTemplate;
export type NotificationUserInputModule = notificationManager.NotificationUserInput;

export class NotificationModuleShowcase {
  static createBundleOption(bundleName: string): NotificationCommonDefModule {
    return {
      bundle: bundleName
    };
  }

  static createQuickReplyInput(inputKey: string): NotificationUserInputModule {
    return {
      inputKey: inputKey
    };
  }

  static createReplyButton(title: string, agent: WantAgent, userInput: NotificationUserInputModule,
    priorityLabel: string): NotificationActionButtonModule {
    return {
      title: title,
      wantAgent: agent,
      userInput: userInput,
      extras: {
        actionName: 'reply',
        priority: priorityLabel
      }
    };
  }

  static createActionButton(title: string, agent: WantAgent, actionName: string): NotificationActionButtonModule {
    return {
      title: title,
      wantAgent: agent,
      extras: {
        actionName: actionName
      }
    };
  }

  static createDigestTemplate(messageCount: number, progressValue: number): NotificationTemplateModule {
    return {
      name: 'downloadTemplate',
      data: {
        title: 'Rich notification sync',
        fileName: `${messageCount} grouped messages`,
        progressValue: progressValue
      }
    };
  }

  static summarizeNotificationFlags(request: notificationManager.NotificationRequest): string {
    const flags = request.notificationFlags as NotificationFlagsModule | undefined;
    if (!flags) {
      return 'Flags pending';
    }

    return `${NotificationModuleShowcase.flagPart(flags.soundEnabled, 'sound')} ${NotificationModuleShowcase.flagPart(flags.vibrationEnabled, 'vibration')}`;
  }

  static flagPart(value: number | undefined, label: string): string {
    if (value === 1) {
      return `${label}:on`;
    }
    if (value === 2) {
      return `${label}:off`;
    }
    return `${label}:default`;
  }
}