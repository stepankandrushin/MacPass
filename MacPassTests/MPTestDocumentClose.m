//
//  MPTestDocumentClose.m
//  MacPassTests
//
//  A closed document has to leave memory with its window controller, its window and its nodes.
//

#import <XCTest/XCTest.h>
#import <KeePassKit/KeePassKit.h>

#import "MPDocument.h"

@interface MPTestDocumentClose : XCTestCase

@property (strong) NSURL *folder;

@end

@implementation MPTestDocumentClose

- (void)setUp {
  [super setUp];
  self.folder = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES];
  [NSFileManager.defaultManager createDirectoryAtURL:self.folder withIntermediateDirectories:YES attributes:nil error:nil];
}

- (void)tearDown {
  for(NSDocument *document in [NSDocumentController.sharedDocumentController.documents copy]) {
    if([document.fileURL.path hasPrefix:self.folder.path]) {
      [document close];
    }
  }
  [self _spin:0.5];
  [NSFileManager.defaultManager removeItemAtURL:self.folder error:nil];
  [super tearDown];
}

- (void)_spin:(NSTimeInterval)seconds {
  [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}

/*
 A copy of a test database, opened in a window of its own as the user opens it, and unlocked as the password input does it.
 MPDocumentController keeps it out of the recent documents in a test run.
 */
- (MPDocument *)_open:(NSString *)name unlock:(BOOL)unlock {
  NSURL *source = [[NSBundle bundleForClass:self.class] URLForResource:name.stringByDeletingPathExtension withExtension:name.pathExtension];
  NSURL *url = [self.folder URLByAppendingPathComponent:name];
  NSError *error;
  XCTAssertTrue([NSFileManager.defaultManager copyItemAtURL:source toURL:url error:&error], @"%@", error);

  XCTestExpectation *opened = [self expectationWithDescription:name];
  __block MPDocument *document;
  [NSDocumentController.sharedDocumentController openDocumentWithContentsOfURL:url display:YES completionHandler:^(NSDocument *openedDocument, BOOL wasOpen, NSError *openError) {
    XCTAssertNotNil(openedDocument, @"%@", openError);
    document = (MPDocument *)openedDocument;
    [opened fulfill];
  }];
  [self waitForExpectations:@[opened] timeout:10];

  if(unlock) {
    KPKCompositeKey *key = [[KPKCompositeKey alloc] init];
    [key addKey:[KPKKey keyWithPassword:@"1234"]];
    XCTAssertTrue([document unlockWithPassword:key keyFileURL:nil error:&error], @"%@", error);
  }
  [self _spin:0.5];
  return document;
}

/* Opens both, puts the first in a tab beside the other when there is one, closes it as Cmd-W does and checks that nothing of it is left. */
- (void)_checkClosing:(NSString *)name besides:(NSString *)other unlock:(BOOL)unlock {
  __weak MPDocument *weakDocument;
  __weak NSWindowController *weakWindowController;
  __weak NSWindow *weakWindow;
  __weak KPKMetaData *weakMetaData;
  __weak KPKGroup *weakGroup;
  __weak KPKEntry *weakEntry;
  NSUInteger openBefore = NSDocumentController.sharedDocumentController.documents.count;

  @autoreleasepool {
    MPDocument *stays = other ? [self _open:other unlock:unlock] : nil;
    MPDocument *closes = [self _open:name unlock:unlock];
    NSWindow *window = closes.windowControllers.firstObject.window;
    XCTAssertNotNil(window);
    if(stays) {
      [stays.windowControllers.firstObject.window addTabbedWindow:window ordered:NSWindowAbove];
      [window makeKeyAndOrderFront:nil];
      [self _spin:0.5];
      XCTAssertEqual(window.tabbedWindows.count, 2);
    }
    weakDocument = closes;
    weakWindowController = closes.windowControllers.firstObject;
    weakWindow = window;
    weakMetaData = closes.tree.metaData;
    /* the test .kdb has groups and no entry, the .kdbx an entry in its root and no other group */
    weakGroup = closes.tree.allGroups.lastObject ?: closes.tree.root;
    weakEntry = closes.tree.allEntries.lastObject;
    if(unlock) {
      XCTAssertNotNil(weakGroup);
    }

    XCTAssertNoThrow([window performClose:nil]);
    [self _spin:1];
  }
  @autoreleasepool {
    [self _spin:1];
  }

  XCTAssertEqual(NSDocumentController.sharedDocumentController.documents.count, openBefore + (other ? 1 : 0));
  XCTAssertNil(weakDocument, @"the closed document is still alive");
  XCTAssertNil(weakWindowController, @"its window controller is still alive");
  XCTAssertNil(weakWindow, @"its window is still alive");
  XCTAssertNil(weakMetaData, @"its meta data is still alive");
  XCTAssertNil(weakGroup, @"its groups are still alive");
  XCTAssertNil(weakEntry, @"its entries are still alive");
}

/* What AppKit does on the main queue after a close has to run within a test, or it holds the document until the suite ends. */
- (void)testTheMainQueueRunsDuringATest {
  XCTestExpectation *ran = [self expectationWithDescription:@"main queue"];
  dispatch_async(dispatch_get_main_queue(), ^{
    [ran fulfill];
  });
  [self waitForExpectations:@[ran] timeout:5];
}

- (void)testClosingAnUnlockedKdbTabFreesItsDocumentAndNodes {
  [self _checkClosing:@"Test_Password_1234.kdb" besides:@"Test_Password_1234.kdbx" unlock:YES];
}

- (void)testClosingAnUnlockedKdbxTabFreesItsDocumentAndNodes {
  [self _checkClosing:@"Test_Password_1234.kdbx" besides:@"Test_Password_1234.kdb" unlock:YES];
}

- (void)testClosingALockedWindowFreesItsWindowController {
  [self _checkClosing:@"Test_Password_1234.kdbx" besides:nil unlock:NO];
}

@end
