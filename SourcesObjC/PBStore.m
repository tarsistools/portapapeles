#import "PBStore.h"

@interface PBStore ()
@property (nonatomic, readwrite) NSMutableArray<PBItem *> *mutableItems;
@property (nonatomic, strong) NSURL *imagesURL;
@property (nonatomic, strong) NSURL *historyURL;
@property (nonatomic, strong) NSCache<NSString *, NSImage *> *imageCache;
@property (nonatomic, copy, nullable) dispatch_block_t saveBlock;
@end

@implementation PBStore

- (instancetype)init {
    self = [super init];
    if (self) {
        _mutableItems = [NSMutableArray array];
        _imageCache = [[NSCache alloc] init];
        _imageCache.countLimit = 60;

        NSURL *support = [[[NSFileManager defaultManager]
            URLsForDirectory:NSApplicationSupportDirectory
                   inDomains:NSUserDomainMask] firstObject];
        NSURL *base = [support URLByAppendingPathComponent:@"Portapapeles" isDirectory:YES];
        _imagesURL = [base URLByAppendingPathComponent:@"images" isDirectory:YES];
        _historyURL = [base URLByAppendingPathComponent:@"history.json" isDirectory:NO];
        [[NSFileManager defaultManager] createDirectoryAtURL:_imagesURL
                                 withIntermediateDirectories:YES
                                                  attributes:nil
                                                       error:NULL];
    }
    return self;
}

- (NSArray<PBItem *> *)items {
    return [self.mutableItems copy];
}

#pragma mark - Persistencia

- (void)load {
    NSData *data = [NSData dataWithContentsOfURL:self.historyURL];
    if (!data.length) return;

    NSArray *array = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![array isKindOfClass:[NSArray class]]) return;

    NSMutableArray<PBItem *> *loaded = [NSMutableArray array];
    for (NSDictionary *dictionary in array) {
        if (![dictionary isKindOfClass:[NSDictionary class]]) continue;
        PBItem *item = [PBItem itemFromDictionary:dictionary];
        if (item.kind == PBItemKindImage && item.imageFileName) {
            NSURL *url = [self.imagesURL URLByAppendingPathComponent:item.imageFileName];
            if (![[NSFileManager defaultManager] fileExistsAtPath:url.path]) continue;
        }
        [loaded addObject:item];
    }
    self.mutableItems = loaded;
    [self sortItems];
}

- (void)saveNow {
    if (self.saveBlock) {
        dispatch_block_cancel(self.saveBlock);
        self.saveBlock = nil;
    }

    NSMutableArray *array = [NSMutableArray array];
    for (PBItem *item in self.mutableItems) {
        [array addObject:[item dictionaryRepresentation]];
    }

    NSData *data = [NSJSONSerialization dataWithJSONObject:array options:NSJSONWritingPrettyPrinted error:NULL];
    if (data) {
        [data writeToURL:self.historyURL atomically:YES];
    }
}

- (void)scheduleSave {
    __weak typeof(self) weakSelf = self;
    if (self.saveBlock) dispatch_block_cancel(self.saveBlock);
    self.saveBlock = dispatch_block_create(0, ^{
        [weakSelf saveNow];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), self.saveBlock);
}

- (void)notifyChange {
    if (self.onChange) self.onChange();
}

#pragma mark - Añadir

- (void)addText:(NSString *)text rtf:(NSData *)rtf html:(NSData *)html {
    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length) return;

    NSString *signature = PBSHA256([text dataUsingEncoding:NSUTF8StringEncoding]);
    if ([self bumpSignature:signature]) return;

    PBItem *item = [PBItem new];
    item.kind = PBItemKindText;
    item.text = text;
    item.rtfData = rtf;
    item.htmlData = html;
    item.signature = signature;
    [self insertItem:item];
}

- (void)addImagePNG:(NSData *)pngData width:(NSInteger)width height:(NSInteger)height {
    NSString *signature = PBSHA256(pngData);
    if ([self bumpSignature:signature]) return;

    NSString *fileName = [NSString stringWithFormat:@"%@.png", [NSUUID UUID].UUIDString];
    NSURL *url = [self.imagesURL URLByAppendingPathComponent:fileName];
    if (![pngData writeToURL:url atomically:YES]) return;

    PBItem *item = [PBItem new];
    item.kind = PBItemKindImage;
    item.imageFileName = fileName;
    item.imageWidth = width;
    item.imageHeight = height;
    item.signature = signature;
    [self insertItem:item];
}

- (void)addFiles:(NSArray<NSURL *> *)urls {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    for (NSURL *url in urls) {
        if (url.path.length) [paths addObject:url.path];
    }
    if (!paths.count) return;

    NSMutableData *signatureData = [NSMutableData data];
    for (NSString *path in paths) {
        [signatureData appendData:[path dataUsingEncoding:NSUTF8StringEncoding]];
        unsigned char separator = 0;
        [signatureData appendBytes:&separator length:1];
    }
    NSString *signature = PBSHA256(signatureData);
    if ([self bumpSignature:signature]) return;

    PBItem *item = [PBItem new];
    item.kind = PBItemKindFiles;
    item.filePaths = paths;
    item.signature = signature;
    [self insertItem:item];
}

- (BOOL)bumpSignature:(NSString *)signature {
    NSUInteger index = [self.mutableItems indexOfObjectPassingTest:^BOOL(PBItem *item, NSUInteger idx, BOOL *stop) {
        return [item.signature isEqualToString:signature];
    }];
    if (index == NSNotFound) return NO;

    PBItem *existing = self.mutableItems[index];
    [self.mutableItems removeObjectAtIndex:index];
    existing.date = [NSDate date];
    [self.mutableItems insertObject:existing atIndex:0];
    [self sortItems];
    [self scheduleSave];
    [self notifyChange];
    return YES;
}

- (void)insertItem:(PBItem *)item {
    [self.mutableItems insertObject:item atIndex:0];
    [self sortItems];
    [self enforceLimitInternal];
    [self scheduleSave];
    [self notifyChange];
}

#pragma mark - Modificar

- (void)togglePin:(NSString *)itemID {
    for (PBItem *item in self.mutableItems) {
        if ([item.itemID isEqualToString:itemID]) {
            item.pinned = !item.pinned;
            [self sortItems];
            [self scheduleSave];
            [self notifyChange];
            return;
        }
    }
}

- (void)deleteItem:(NSString *)itemID {
    NSUInteger index = [self.mutableItems indexOfObjectPassingTest:^BOOL(PBItem *item, NSUInteger idx, BOOL *stop) {
        return [item.itemID isEqualToString:itemID];
    }];
    if (index == NSNotFound) return;

    [self deleteImageFileForItem:self.mutableItems[index]];
    [self.mutableItems removeObjectAtIndex:index];
    [self scheduleSave];
    [self notifyChange];
}

- (void)clearKeepingPinned:(BOOL)keepPinned {
    if (keepPinned) {
        NSMutableArray<PBItem *> *remaining = [NSMutableArray array];
        for (PBItem *item in self.mutableItems) {
            if (item.pinned) {
                [remaining addObject:item];
            } else {
                [self deleteImageFileForItem:item];
            }
        }
        self.mutableItems = remaining;
    } else {
        for (PBItem *item in self.mutableItems) {
            [self deleteImageFileForItem:item];
        }
        [self.mutableItems removeAllObjects];
    }
    [self scheduleSave];
    [self notifyChange];
}

- (void)enforceLimit {
    [self enforceLimitInternal];
    [self scheduleSave];
    [self notifyChange];
}

- (void)enforceLimitInternal {
    [self sortItems];
    NSInteger limit = PBSettings.shared.maxItems;
    NSInteger unpinnedCount = 0;
    for (PBItem *item in self.mutableItems) {
        if (!item.pinned) unpinnedCount++;
    }

    while (unpinnedCount > limit) {
        NSInteger indexToRemove = NSNotFound;
        for (NSInteger index = (NSInteger)self.mutableItems.count - 1; index >= 0; index--) {
            if (!self.mutableItems[index].pinned) {
                indexToRemove = index;
                break;
            }
        }
        if (indexToRemove == NSNotFound) break;
        [self deleteImageFileForItem:self.mutableItems[indexToRemove]];
        [self.mutableItems removeObjectAtIndex:indexToRemove];
        unpinnedCount--;
    }
}

- (void)sortItems {
    [self.mutableItems sortUsingComparator:^NSComparisonResult(PBItem *lhs, PBItem *rhs) {
        if (lhs.pinned != rhs.pinned) {
            return lhs.pinned ? NSOrderedAscending : NSOrderedDescending;
        }
        return [rhs.date compare:lhs.date];
    }];
}

- (void)deleteImageFileForItem:(PBItem *)item {
    if (item.kind != PBItemKindImage || !item.imageFileName) return;
    [self.imageCache removeObjectForKey:item.imageFileName];
    NSURL *url = [self.imagesURL URLByAppendingPathComponent:item.imageFileName];
    [[NSFileManager defaultManager] removeItemAtURL:url error:NULL];
}

#pragma mark - Consultar y usar

- (NSArray<PBItem *> *)filteredWithQuery:(NSString *)query {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length) return [self.mutableItems copy];

    NSMutableArray<PBItem *> *result = [NSMutableArray array];
    for (PBItem *item in self.mutableItems) {
        NSRange range = [item.searchableText rangeOfString:trimmed
                                                   options:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch];
        if (range.location != NSNotFound) [result addObject:item];
    }
    return result;
}

- (NSImage *)imageForItem:(PBItem *)item {
    if (item.kind != PBItemKindImage || !item.imageFileName) return nil;
    NSImage *cached = [self.imageCache objectForKey:item.imageFileName];
    if (cached) return cached;

    NSURL *url = [self.imagesURL URLByAppendingPathComponent:item.imageFileName];
    NSImage *image = [[NSImage alloc] initWithContentsOfURL:url];
    if (image) [self.imageCache setObject:image forKey:item.imageFileName];
    return image;
}

- (BOOL)copyItemToPasteboard:(PBItem *)item plainText:(BOOL)plainText {
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];

    switch (item.kind) {
        case PBItemKindText: {
            [pasteboard setString:item.text ?: @"" forType:NSPasteboardTypeString];
            if (!plainText) {
                if (item.rtfData) [pasteboard setData:item.rtfData forType:NSPasteboardTypeRTF];
                if (item.htmlData) [pasteboard setData:item.htmlData forType:NSPasteboardTypeHTML];
            }
            return YES;
        }
        case PBItemKindImage: {
            if (!item.imageFileName) return NO;
            NSURL *url = [self.imagesURL URLByAppendingPathComponent:item.imageFileName];
            NSData *png = [NSData dataWithContentsOfURL:url];
            if (!png) return NO;
            [pasteboard setData:png forType:NSPasteboardTypePNG];
            NSBitmapImageRep *rep = [NSBitmapImageRep imageRepWithData:png];
            NSData *tiff = rep.TIFFRepresentation;
            if (tiff) [pasteboard setData:tiff forType:NSPasteboardTypeTIFF];
            return YES;
        }
        case PBItemKindFiles: {
            NSMutableArray<NSURL *> *urls = [NSMutableArray array];
            for (NSString *path in item.filePaths) {
                [urls addObject:[NSURL fileURLWithPath:path]];
            }
            return [pasteboard writeObjects:urls];
        }
    }
}

@end
