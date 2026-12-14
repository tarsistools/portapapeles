#import "PBCommon.h"
#import <CommonCrypto/CommonDigest.h>
#import <Carbon/Carbon.h>

static NSString *PBKindString(PBItemKind kind) {
    switch (kind) {
        case PBItemKindImage: return @"image";
        case PBItemKindFiles: return @"files";
        default: return @"text";
    }
}

static PBItemKind PBKindFromString(NSString *value) {
    if ([value isEqualToString:@"image"]) return PBItemKindImage;
    if ([value isEqualToString:@"files"]) return PBItemKindFiles;
    return PBItemKindText;
}

static NSString *PBBase64(NSData *data) {
    return [data base64EncodedStringWithOptions:0];
}

static NSData *PBBytes(NSString *string) {
    if (!string.length) return nil;
    return [[NSData alloc] initWithBase64EncodedString:string options:0];
}

NSImage *PBSymbol(NSString *name, CGFloat pointSize, NSFontWeight weight) {
    NSImage *base = [NSImage imageWithSystemSymbolName:name accessibilityDescription:nil];
    if (!base) return nil;
    NSImageSymbolConfiguration *configuration =
        [NSImageSymbolConfiguration configurationWithPointSize:pointSize weight:weight];
    NSImage *image = [base imageWithSymbolConfiguration:configuration];
    image.template = YES;
    return image;
}

NSString *PBSHA256(NSData *data) {
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return hex;
}

NSString *PBRelativeDateString(NSDate *date) {
    NSTimeInterval delta = -[date timeIntervalSinceNow];
    if (delta < 45) return @"ahora";
    if (delta < 3600) return [NSString stringWithFormat:@"hace %ld min", (long)(delta / 60)];
    if (delta < 86400) return [NSString stringWithFormat:@"hace %ld h", (long)(delta / 3600)];
    if (delta < 172800) return @"ayer";

    static NSDateFormatter *formatter = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [NSDateFormatter new];
        formatter.dateStyle = NSDateFormatterMediumStyle;
        formatter.timeStyle = NSDateFormatterShortStyle;
    });
    return [formatter stringFromDate:date];
}

@implementation PBItem

- (instancetype)init {
    self = [super init];
    if (self) {
        _itemID = [NSUUID UUID].UUIDString;
        _date = [NSDate date];
        _signature = @"";
        _kind = PBItemKindText;
    }
    return self;
}

- (NSDictionary *)dictionaryRepresentation {
    NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];
    dictionary[@"id"] = self.itemID ?: [NSUUID UUID].UUIDString;
    dictionary[@"kind"] = PBKindString(self.kind);
    dictionary[@"date"] = @([self.date timeIntervalSince1970]);
    dictionary[@"signature"] = self.signature ?: @"";
    dictionary[@"pinned"] = @(self.pinned);
    if (self.text) dictionary[@"text"] = self.text;
    if (self.rtfData) dictionary[@"rtf"] = PBBase64(self.rtfData);
    if (self.htmlData) dictionary[@"html"] = PBBase64(self.htmlData);
    if (self.imageFileName) dictionary[@"imageFile"] = self.imageFileName;
    if (self.imageWidth) dictionary[@"imageW"] = @(self.imageWidth);
    if (self.imageHeight) dictionary[@"imageH"] = @(self.imageHeight);
    if (self.filePaths) dictionary[@"files"] = self.filePaths;
    return dictionary;
}

+ (instancetype)itemFromDictionary:(NSDictionary *)dictionary {
    PBItem *item = [PBItem new];
    if (dictionary[@"id"]) item.itemID = dictionary[@"id"];
    item.kind = PBKindFromString(dictionary[@"kind"] ?: @"text");
    item.text = dictionary[@"text"];
    item.rtfData = PBBytes(dictionary[@"rtf"]);
    item.htmlData = PBBytes(dictionary[@"html"]);
    item.imageFileName = dictionary[@"imageFile"];
    item.imageWidth = [dictionary[@"imageW"] integerValue];
    item.imageHeight = [dictionary[@"imageH"] integerValue];
    item.filePaths = dictionary[@"files"];
    NSTimeInterval timestamp = [dictionary[@"date"] doubleValue];
    item.date = timestamp > 0 ? [NSDate dateWithTimeIntervalSince1970:timestamp] : [NSDate date];
    item.signature = dictionary[@"signature"] ?: @"";
    item.pinned = [dictionary[@"pinned"] boolValue];
    return item;
}

- (NSString *)preview {
    switch (self.kind) {
        case PBItemKindText: {
            NSString *raw = self.text ?: @"";
            NSString *collapsed = [raw stringByReplacingOccurrencesOfString:@"\r\n" withString:@" "];
            collapsed = [collapsed stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
            collapsed = [collapsed stringByReplacingOccurrencesOfString:@"\t" withString:@" "];
            collapsed = [collapsed stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            return collapsed.length ? collapsed : @"(texto vacío)";
        }
        case PBItemKindImage:
            if (self.imageWidth > 0 && self.imageHeight > 0) {
                return [NSString stringWithFormat:@"Imagen %ld × %ld", (long)self.imageWidth, (long)self.imageHeight];
            }
            return @"Imagen";
        case PBItemKindFiles: {
            NSMutableArray<NSString *> *names = [NSMutableArray array];
            for (NSString *path in self.filePaths) {
                [names addObject:path.lastPathComponent];
            }
            return [names componentsJoinedByString:@"  ·  "];
        }
    }
}

- (NSString *)detailText {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    switch (self.kind) {
        case PBItemKindText: {
            NSUInteger count = self.text.length;
            [parts addObject:count == 1 ? @"1 carácter" : [NSString stringWithFormat:@"%lu caracteres", (unsigned long)count]];
            break;
        }
        case PBItemKindImage:
            [parts addObject:@"Imagen"];
            break;
        case PBItemKindFiles: {
            NSUInteger count = self.filePaths.count;
            [parts addObject:count == 1 ? @"1 archivo" : [NSString stringWithFormat:@"%lu archivos", (unsigned long)count]];
            break;
        }
    }
    if (self.pinned) [parts addObject:@"fijado"];
    [parts addObject:PBRelativeDateString(self.date)];
    return [parts componentsJoinedByString:@" · "];
}

- (NSString *)searchableText {
    switch (self.kind) {
        case PBItemKindText:
            return self.text ?: @"";
        case PBItemKindImage:
            return [NSString stringWithFormat:@"imagen %ld %ld", (long)self.imageWidth, (long)self.imageHeight];
        case PBItemKindFiles:
            return [self.filePaths componentsJoinedByString:@" "] ?: @"";
    }
}

@end

@implementation PBSettings

+ (PBSettings *)shared {
    static PBSettings *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [PBSettings new];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [[NSUserDefaults standardUserDefaults] registerDefaults:@{
            @"hotKeyCode": @(kVK_ANSI_V),
            @"hotKeyModifiers": @((UInt32)cmdKey | (UInt32)shiftKey),
            @"hotKeyDisplay": @"⌘⇧V",
            @"maxItems": @100,
            @"autoPaste": @YES
        }];
    }
    return self;
}

- (UInt32)hotKeyCode {
    return (UInt32)[NSUserDefaults.standardUserDefaults integerForKey:@"hotKeyCode"];
}

- (void)setHotKeyCode:(UInt32)hotKeyCode {
    [NSUserDefaults.standardUserDefaults setInteger:hotKeyCode forKey:@"hotKeyCode"];
}

- (UInt32)hotKeyModifiers {
    return (UInt32)[NSUserDefaults.standardUserDefaults integerForKey:@"hotKeyModifiers"];
}

- (void)setHotKeyModifiers:(UInt32)hotKeyModifiers {
    [NSUserDefaults.standardUserDefaults setInteger:hotKeyModifiers forKey:@"hotKeyModifiers"];
}

- (NSString *)hotKeyDisplayText {
    NSString *value = [NSUserDefaults.standardUserDefaults stringForKey:@"hotKeyDisplay"];
    return value.length ? value : @"⌘⇧V";
}

- (void)setHotKeyDisplayText:(NSString *)hotKeyDisplayText {
    [NSUserDefaults.standardUserDefaults setObject:hotKeyDisplayText forKey:@"hotKeyDisplay"];
}

- (NSInteger)maxItems {
    NSInteger value = [NSUserDefaults.standardUserDefaults integerForKey:@"maxItems"];
    return MAX(10, value);
}

- (void)setMaxItems:(NSInteger)maxItems {
    [NSUserDefaults.standardUserDefaults setInteger:maxItems forKey:@"maxItems"];
}

- (BOOL)autoPaste {
    return [NSUserDefaults.standardUserDefaults boolForKey:@"autoPaste"];
}

- (void)setAutoPaste:(BOOL)autoPaste {
    [NSUserDefaults.standardUserDefaults setBool:autoPaste forKey:@"autoPaste"];
}

- (BOOL)didPromptAccessibility {
    return [NSUserDefaults.standardUserDefaults boolForKey:@"didPromptAccessibility"];
}

- (void)setDidPromptAccessibility:(BOOL)didPromptAccessibility {
    [NSUserDefaults.standardUserDefaults setBool:didPromptAccessibility forKey:@"didPromptAccessibility"];
}

@end
