#import "PBStore.h"

NS_ASSUME_NONNULL_BEGIN

@interface PBMonitor : NSObject
- (instancetype)initWithStore:(PBStore *)store;
- (void)start;
- (void)stop;
- (void)noteExternalWrite;
@end

NS_ASSUME_NONNULL_END
