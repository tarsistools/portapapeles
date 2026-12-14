#import "PBCommon.h"

NS_ASSUME_NONNULL_BEGIN

@interface PBStore : NSObject

@property (nonatomic, readonly) NSArray<PBItem *> *items;
@property (nonatomic, copy, nullable) void (^onChange)(void);

- (void)load;
- (void)saveNow;

- (void)addText:(NSString *)text rtf:(nullable NSData *)rtf html:(nullable NSData *)html;
- (void)addImagePNG:(NSData *)pngData width:(NSInteger)width height:(NSInteger)height;
- (void)addFiles:(NSArray<NSURL *> *)urls;

- (void)togglePin:(NSString *)itemID;
- (void)deleteItem:(NSString *)itemID;
- (void)clearKeepingPinned:(BOOL)keepPinned;
- (void)enforceLimit;

- (NSArray<PBItem *> *)filteredWithQuery:(nullable NSString *)query;
- (nullable NSImage *)imageForItem:(PBItem *)item;
- (BOOL)copyItemToPasteboard:(PBItem *)item plainText:(BOOL)plainText;

@end

NS_ASSUME_NONNULL_END
