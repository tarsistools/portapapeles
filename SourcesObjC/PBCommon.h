#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, PBItemKind) {
    PBItemKindText = 0,
    PBItemKindImage,
    PBItemKindFiles
};

/// Elemento guardado en el historial.
@interface PBItem : NSObject

@property (nonatomic, copy) NSString *itemID;
@property (nonatomic) PBItemKind kind;
@property (nonatomic, copy, nullable) NSString *text;
@property (nonatomic, strong, nullable) NSData *rtfData;
@property (nonatomic, strong, nullable) NSData *htmlData;
@property (nonatomic, copy, nullable) NSString *imageFileName;
@property (nonatomic) NSInteger imageWidth;
@property (nonatomic) NSInteger imageHeight;
@property (nonatomic, copy, nullable) NSArray<NSString *> *filePaths;
@property (nonatomic, strong) NSDate *date;
@property (nonatomic, copy) NSString *signature;
@property (nonatomic) BOOL pinned;

- (NSDictionary *)dictionaryRepresentation;
+ (instancetype)itemFromDictionary:(NSDictionary *)dictionary;

- (NSString *)preview;
- (NSString *)detailText;
- (NSString *)searchableText;

@end

/// Preferencias persistentes.
@interface PBSettings : NSObject

@property (class, nonatomic, readonly) PBSettings *shared;

@property (nonatomic) UInt32 hotKeyCode;
@property (nonatomic) UInt32 hotKeyModifiers;
@property (nonatomic, copy) NSString *hotKeyDisplayText;
@property (nonatomic) NSInteger maxItems;
@property (nonatomic) BOOL autoPaste;
@property (nonatomic) BOOL didPromptAccessibility;

@end

FOUNDATION_EXPORT NSImage * _Nullable PBSymbol(NSString *name, CGFloat pointSize, NSFontWeight weight);
FOUNDATION_EXPORT NSString *PBSHA256(NSData *data);
FOUNDATION_EXPORT NSString *PBRelativeDateString(NSDate *date);

NS_ASSUME_NONNULL_END
